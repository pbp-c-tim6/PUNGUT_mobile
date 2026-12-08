import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'badges_page.dart';
import 'models.dart';

/// Modul 5 - Kelola user (khusus admin, aksesnya dicek di server).
/// Data: GET /api/gamification/admin/users/?q=&status=&page=
///       POST /api/gamification/admin/users/{id}/toggle-active/
class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  static const _path = '/api/gamification/admin/users/';
  // status filter -> (label, kunci di counts)
  static const _tabs = {'all': ('Semua', 'total'), 'active': ('Aktif', 'active'), 'banned': ('Diblokir', 'banned')};

  final _search = TextEditingController();
  String _status = 'all';
  String _query = '';
  AdminUserPage? _data;
  List<AdminUser> _users = [];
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
      final json = await _api.get(_path, query: {'status': _status, 'q': _query, 'page': '$page'});
      if (!mounted || request != _latestRequest) return;
      final data = AdminUserPage.fromJson(json as Map<String, dynamic>);
      setState(() {
        _data = data;
        _counts = data.counts;
        _users = more ? [..._users, ...data.users] : data.users;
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

  void _change({String? status, String? query}) {
    setState(() {
      _status = status ?? _status;
      _query = (query ?? _query).trim();
      _data = null;
    });
    _load();
  }

  Future<void> _toggle(AdminUser user) async {
    final blocking = user.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(blocking ? 'Blokir ${user.name}?' : 'Aktifkan ${user.name}?'),
        content: Text(
          blocking ? 'User ini tidak akan bisa login sampai diaktifkan lagi.' : 'User ini bisa login lagi.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(blocking ? 'Blokir' : 'Aktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busyId != null) return;

    setState(() => _busyId = user.id);
    String message;
    try {
      final json = await _api.post('$_path${user.id}/toggle-active/') as Map<String, dynamic>;
      message = json['detail'] as String;
      final updated = AdminUser.fromJson(json['user'] as Map<String, dynamic>);
      final stillMatches = _status == 'all' || (_status == 'active') == updated.isActive;
      setState(() {
        _counts = Map<String, int>.from(json['counts'] as Map);
        _users = [
          for (final row in _users)
            if (row.id != updated.id) row else if (stillMatches) updated,
        ];
      });
    } on ApiException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() => _busyId = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kelola User')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari username, nama, atau email',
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
                  for (final tab in _tabs.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          _counts.isEmpty ? tab.value.$1 : '${tab.value.$1} (${_counts[tab.value.$2] ?? 0})',
                        ),
                        selected: _status == tab.key,
                        onSelected: (_) => _change(status: tab.key),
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
          if (_users.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Text(
                _query.isEmpty ? 'Belum ada user di kategori ini.' : 'Tidak ada user yang cocok dengan "$_query".',
                textAlign: TextAlign.center,
              ),
            ),
          for (final user in _users) _card(user),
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

  Widget _card(AdminUser user) {
    final joined = user.dateJoined;
    final busy = _busyId == user.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(user.name, style: Theme.of(context).textTheme.titleMedium)),
                Text(
                  user.isStaff ? 'Admin' : (user.isActive ? 'Aktif' : 'Diblokir'),
                  style: TextStyle(
                    color: user.isActive ? PungutColors.green : PungutColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Text(
              ['@${user.username}', if (user.email.isNotEmpty) user.email].join(' · '),
              style: const TextStyle(color: PungutColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Text(
              [
                '${user.reportCount} laporan',
                '${user.eventCount} event',
                if (user.neighborhood.isNotEmpty) user.neighborhood,
                'gabung ${joined.day}/${joined.month}/${joined.year}',
              ].join(' · '),
            ),
            // shortcut: tombol disembunyikan untuk semua admin; superuser yang mau memblokir admin pakai web.
            if (!user.isStaff) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: user.isActive
                    ? OutlinedButton(
                        onPressed: _busyId == null ? () => _toggle(user) : null,
                        child: Text(busy ? 'Memproses...' : 'Blokir'),
                      )
                    : FilledButton(
                        onPressed: _busyId == null ? () => _toggle(user) : null,
                        child: Text(busy ? 'Memproses...' : 'Aktifkan'),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
