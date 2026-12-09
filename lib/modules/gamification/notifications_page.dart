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
          // Seperti di web: tombolnya hanya muncul kalau ada yang belum dibaca.
          if (_unread > 0) TextButton(onPressed: _readAll, child: const Text('Tandai semua dibaca')),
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
                      label: Text(e.key == 'unread' && _unread > 0 ? '${e.value} $_unread' : e.value),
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
    // Daftar bergrup seperti di web: Hari ini / Kemarin / Minggu ini / Lebih lama.
    final today = DateTime.now();
    final rows = <Object>[];
    String? lastGroup;
    for (final item in _items) {
      final group = _group(item.createdAt, today);
      if (group != lastGroup) rows.add(group);
      lastGroup = group;
      rows.add(item);
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is String) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              row.toUpperCase(),
              style: const TextStyle(color: PungutColors.muted, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          );
        }
        final item = row as AppNotification;
        return ListTile(
          tileColor: item.isRead ? null : PungutColors.softGreen,
          leading: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PungutColors.softGreen,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: PungutColors.line),
            ),
            child: Text(
              _initials[item.category] ?? 'SI',
              style: const TextStyle(color: PungutColors.green, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: item.message.isEmpty ? null : Text(item.message),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _time(item.createdAt, today),
                style: const TextStyle(color: PungutColors.muted, fontSize: 12),
              ),
              if (!item.isRead)
                Semantics(
                  label: 'Belum dibaca',
                  child: Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: PungutColors.green, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
          onTap: () => _open(item),
        );
      },
    );
  }

  static const _initials = {'event': 'EV', 'report': 'LA', 'community': 'KO'};
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  // Aturan yang sama dengan _notification_group di web.
  static String _group(DateTime time, DateTime today) {
    final days = _day(today).difference(_day(time)).inDays;
    if (days <= 0) return 'Hari ini';
    if (days == 1) return 'Kemarin';
    if (days < 7) return 'Minggu ini';
    return 'Lebih lama';
  }

  // Web: jam (HH:mm) untuk hari ini, selain itu tanggal ("7 Des").
  static String _time(DateTime time, DateTime today) {
    if (_day(time) == _day(today)) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.day} ${_months[time.month - 1]}';
  }
}
