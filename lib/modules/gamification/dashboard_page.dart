import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'badges_page.dart';
import 'models.dart';

/// Data: GET /api/gamification/me/
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Dashboard Saya')),
        body: const DashboardView(),
      );
}

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

  MyDashboard? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await context.read<Session>().api.get('/api/gamification/me/');
      if (!mounted) return;
      setState(() => _data = MyDashboard.fromJson(json as Map<String, dynamic>));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  Widget _stat(String label, String value, [String? note]) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: PungutColors.muted, fontSize: 12)),
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                Text(note ?? '', style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ),
      );

  List<Widget> _section(String title, List<DashboardItem> items, String empty) => [
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        if (items.isEmpty)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(empty))
        else
          for (final item in items)
            Card(
              margin: const EdgeInsets.only(top: 8),
              child: ListTile(
                title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [_date(item.date), if (item.note.isNotEmpty) item.note].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
      ];

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (_loading && data == null) return const Center(child: CircularProgressIndicator());
    if (_error != null && data == null) {
      return ErrorRetry(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _stat('Sampah terverifikasi', '${data!.totalKg.toStringAsFixed(1)} kg'),
              _stat(
                'Clean-up',
                '${data.cleanups}',
                data.pendingReports > 0 ? '${data.pendingReports} menunggu verifikasi' : null,
              ),
            ],
          ),
          Row(
            children: [
              _stat('Event diikuti', '${data.joinedCount}'),
              _stat(
                'Peringkat',
                data.rank == null ? '-' : '#${data.rank}',
                data.rank == null ? 'Belum masuk' : 'dari ${data.leaderCount} peserta',
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreakCard(streak: data.streak),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Lencana (${data.earnedCount}/${data.badgeTotal})',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const BadgesPage())),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (data.earnedBadges.isEmpty)
            const Text('Belum ada lencana. Selesaikan clean-up pertamamu!')
          else
            for (final badge in data.earnedBadges) BadgeTile(badge: badge),
          ..._section('Event mendatang', data.upcomingEvents, 'Belum ada event yang kamu ikuti.'),
          ..._section('Aktivitas terakhir', data.recentActivities, 'Belum ada aktivitas yang dicatat.'),
        ],
      ),
    );
  }
}
