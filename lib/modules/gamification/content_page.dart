import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'badges_page.dart';
import 'models.dart';

/// Modul 5 - Konten (khusus admin, sama dengan menu Konten di dashboard web).
/// Data: GET /api/gamification/admin/content/?type=&q=&page=
///       POST /api/gamification/admin/content/{type}/{id}/delete/  body: {reason}
class ContentPage extends StatefulWidget {
  const ContentPage({super.key});

  @override
  State<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends State<ContentPage> {
  static const _path = '/api/gamification/admin/content/';

  final _search = TextEditingController();
  String _type = 'activity';
  String _query = '';
  AdminContentPage? _data;
  List<AdminContent> _items = [];
  Map<String, int> _counts = {};
  String? _error;
  int? _busyId;
  bool _loadingMore = false;
  int _latestRequest = 0;

  ApiClient get _api => context.read<Session>().api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_latestRequest;
    final page = more ? _data!.page + 1 : 1;
    setState(() {
      _error = null;
      _loadingMore = more;
    });
    try {
      final json = await _api.get(_path, query: {'type': _type, 'q': _query, 'page': '$page'});
      if (!mounted || request != _latestRequest) return;
      final data = AdminContentPage.fromJson(json as Map<String, dynamic>);
      setState(() {
        _data = data;
        _counts = {for (final k in data.kinds) k.key: k.count};
        _items = more ? [..._items, ...data.items] : data.items;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted || request != _latestRequest) return;
      setState(() => _loadingMore = false);
      if (more) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      } else {
        setState(() => _error = e.message);
      }
    }
  }

  void _change({String? type, String? query}) {
    setState(() {
      _type = type ?? _type;
      _query = (query ?? _query).trim();
      _data = null;
    });
    _load();
  }

  Future<void> _delete(AdminContent item) async {
    final reasons = _data!.reasons;
    var reason = reasons.keys.first;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Hapus konten ini?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('"${item.text}"', maxLines: 3, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: reason,
                decoration: const InputDecoration(labelText: 'Alasan'),
                items: [
                  for (final r in reasons.entries)
                    DropdownMenuItem(value: r.key, child: Text(_capitalize(r.value))),
                ],
                onChanged: (value) => setDialogState(() => reason = value ?? reason),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pemilik konten akan diberi notifikasi. Tindakan ini tidak bisa dibatalkan.',
                style: TextStyle(color: PungutColors.muted, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted || _busyId != null) return;

    setState(() => _busyId = item.id);
    String message;
    try {
      final json = await _api.post('$_path$_type/${item.id}/delete/', body: {'reason': reason})
          as Map<String, dynamic>;
      message = json['detail'] as String;
      setState(() {
        _counts = Map<String, int>.from(json['counts'] as Map);
        _items = [for (final row in _items) if (row.id != item.id) row];
      });
    } on ApiException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() => _busyId = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _capitalize(String text) => text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Konten')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari isi atau nama penulis',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            _change(query: '');
                          },
                        ),
                ),
                onSubmitted: (value) => _change(query: value),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  for (final kind in _data?.kinds ?? const <({String key, String label, int count})>[])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${kind.label} (${_counts[kind.key] ?? kind.count})'),
                        selected: _type == kind.key,
                        onSelected: (_) => _change(type: kind.key),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: _body()),
          ],
        ),
      );

  Widget _body() {
    if (_error != null) return ErrorRetry(message: _error!, onRetry: _load);
    final data = _data;
    if (data == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Text(
                _query.isEmpty ? 'Belum ada konten.' : 'Tidak ada konten yang cocok.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final item in _items) _card(item),
          if (data.hasMore)
            Center(
              child: TextButton(
                onPressed: _loadingMore ? null : () => _load(more: true),
                child: Text(_loadingMore ? 'Memuat...' : 'Muat lebih banyak'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(AdminContent item) {
    final at = item.createdAt;
    final time = '${at.day}/${at.month}/${at.year}, ${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.text, maxLines: 3, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              [if (item.detail.isNotEmpty) item.detail, 'di ${item.where}'].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: PungutColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.authorName} · @${item.authorUsername} · $time',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                if (item.canDelete)
                  OutlinedButton(
                    onPressed: _busyId == null ? () => _delete(item) : null,
                    child: Text(_busyId == item.id ? 'Menghapus...' : 'Hapus'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
