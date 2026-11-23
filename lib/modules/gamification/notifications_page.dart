import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'models.dart';

/// Modul 5 - Notifikasi (dibuka dari ikon lonceng di app bar, hanya untuk user login).
/// Data: GET /api/gamification/notifications/?filter=...
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _filters = {
    'all': 'Semua',
    'unread': 'Belum dibaca',
    'event': 'Event',
    'report': 'Laporan',
    'community': 'Komunitas',
  };

  static const _icons = {
    'event': Icons.event_outlined,
    'report': Icons.report_outlined,
    'community': Icons.forum_outlined,
  };

  String _filter = 'all';
  List<AppNotification> _items = [];
  int _unread = 0;
  bool _loading = true;
  String? _error;
  int _latestRequest = 0;

  ApiClient get _api => context.read<Session>().api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_latestRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await _api.get('/api/gamification/notifications/', query: {'filter': _filter})
          as Map<String, dynamic>;
      if (!mounted || request != _latestRequest) return;
      setState(() {
        _unread = json['unread_count'] as int;
        _items = [
          for (final n in json['results'] as List)
            AppNotification.fromJson(n as Map<String, dynamic>),
        ];
      });
    } on ApiException catch (e) {
      if (!mounted || request != _latestRequest) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && request == _latestRequest) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _open(AppNotification item) async {
    if (item.isRead) return;
    setState(() {
      item.isRead = true;
      _unread = (_unread - 1).clamp(0, _unread);
    });
    try {
      await _api.post('/api/gamification/notifications/${item.id}/read/');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        item.isRead = false;
        _unread++;
      });
      _showSnack(e.message);
    }
  }

  Future<void> _readAll() async {
    try {
      final json = await _api.post('/api/gamification/notifications/read-all/') as Map<String, dynamic>;
      if (!mounted) return;
      final updated = json['updated'] as int;
      _showSnack(updated == 0
          ? 'Tidak ada notifikasi yang belum dibaca.'
          : '$updated notifikasi ditandai dibaca.');
      await _load();
    } on ApiException catch (e) {
      _showSnack(e.message);
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          IconButton(
            tooltip: 'Tandai semua dibaca',
            onPressed: _unread == 0 ? null : _readAll,
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final e in _filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.key == 'unread' && _unread > 0 ? '${e.value} ($_unread)' : e.value),
                      selected: _filter == e.key,
                      onSelected: (_) {
                        setState(() {
                          _filter = e.key;
                          _items = [];
                        });
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: RefreshIndicator(onRefresh: _load, child: _body())),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null || _items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Icon(
            _error != null ? Icons.cloud_off_outlined : Icons.notifications_none,
            size: 48,
            color: PungutColors.muted,
          ),
          const SizedBox(height: 12),
          Text(_error ?? 'Belum ada notifikasi.', textAlign: TextAlign.center),
          if (_error != null)
            Center(child: TextButton(onPressed: _load, child: const Text('Coba lagi'))),
        ],
      );
    }
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: PungutColors.line),
      itemBuilder: (context, i) {
        final item = _items[i];
        return ListTile(
          tileColor: item.isRead ? null : PungutColors.softGreen,
          leading: Icon(_icons[item.category] ?? Icons.info_outline, color: PungutColors.green),
          title: Text(
            item.title,
            style: TextStyle(fontWeight: item.isRead ? FontWeight.normal : FontWeight.w600),
          ),
          subtitle: Text(
            [if (item.message.isNotEmpty) item.message, _timeAgo(item.createdAt)].join('\n'),
          ),
          isThreeLine: item.message.isNotEmpty,
          onTap: () => _open(item),
        );
      },
    );
  }

  static String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
    if (diff.inDays < 1) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return '${time.day}/${time.month}/${time.year}';
  }
}
