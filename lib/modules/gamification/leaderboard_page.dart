import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'admin_dashboard_page.dart';
import 'dashboard_page.dart';
import 'models.dart';

/// Modul 5 - Gamifikasi, Analytics & System Administration (PIC: Muhammad Sabri).
/// Data: GET /api/gamification/leaderboard/?period=month|all|neighborhood
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  static const _periods = {
    'month': 'Bulan ini',
    'all': 'Semua',
    'neighborhood': 'Lingkungan',
  };

  String _period = 'month';
  Leaderboard? _data;
  String? _error;
  bool _loading = true;
  bool? _wasLoggedIn;
  int _latestRequest = 0;

  Future<void> _load() async {
    final request = ++_latestRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await context
          .read<Session>()
          .api
          .get('/api/gamification/leaderboard/', query: {'period': _period});
      if (!mounted || request != _latestRequest) return;
      setState(() => _data = Leaderboard.fromJson(json as Map<String, dynamic>));
    } on ApiException catch (e) {
      if (!mounted || request != _latestRequest) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && request == _latestRequest) {
        setState(() => _loading = false);
      }
    }
  }

  void _selectPeriod(String period) {
    if (period == _period) return;
    setState(() => _period = period);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    // Muat ulang saat pertama tampil dan setiap kali status login berubah
    // (peringkat "Lingkungan" bergantung pada user yang login).
    final loggedIn = context.select<Session, bool>((s) => s.isLoggedIn);
    if (_wasLoggedIn != loggedIn) {
      _wasLoggedIn = loggedIn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (loggedIn) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const DashboardPage())),
              icon: const Icon(Icons.insights_outlined),
              label: const Text('Dashboard Saya'),
            ),
            const SizedBox(height: 12),
          ],
          if (context.select<Session, bool>((s) => s.isAdmin)) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AdminDashboardPage())),
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Dashboard Admin'),
            ),
            const SizedBox(height: 12),
          ],
          SegmentedButton<String>(
            segments: [
              for (final e in _periods.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {_period},
            showSelectedIcon: false,
            onSelectionChanged: (s) => _selectPeriod(s.first),
          ),
          const SizedBox(height: 16),
          ..._content(),
        ],
      ),
    );
  }

  List<Widget> _content() {
    if (_loading && _data?.period != _period) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 80),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [
        _Message(
          icon: Icons.cloud_off_outlined,
          text: _error!,
          action: FilledButton(onPressed: _load, child: const Text('Coba lagi')),
        ),
      ];
    }
    final data = _data!;
    if (data.needsNeighborhood) {
      return [
        _Message(
          icon: Icons.location_city_outlined,
          text: _wasLoggedIn == true
              ? 'Isi lingkungan kamu di profil untuk melihat peringkat di lingkunganmu.'
              : 'Masuk untuk melihat peringkat di lingkunganmu.',
        ),
      ];
    }
    return [
      _SummaryCard(data: data),
      const SizedBox(height: 16),
      if (data.entries.isEmpty)
        const _Message(
          icon: Icons.emoji_events_outlined,
          text: 'Belum ada kontribusi terverifikasi di periode ini.',
        )
      else
        for (final entry in data.entries) _LeaderRow(entry: entry),
    ];
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final Leaderboard data;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Expanded(
          child: Column(
            children: [
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              Text(label, style: const TextStyle(color: PungutColors.muted, fontSize: 12)),
            ],
          ),
        );

    return Card(
      color: PungutColors.softGreen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            stat('${data.participantCount}', 'Relawan'),
            stat('${data.totalWasteKg.toStringAsFixed(1)} kg', 'Sampah terkumpul'),
            stat('${data.totalPoints}', 'Total poin'),
          ],
        ),
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.entry});

  final LeaderboardEntry entry;

  static const _medals = {
    1: Color(0xFFD4A017),
    2: Color(0xFF9EA7AD),
    3: Color(0xFFB0703C),
  };

  @override
  Widget build(BuildContext context) {
    final medal = _medals[entry.rank];
    final avatar = entry.avatarUrl;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '#${entry.rank}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: medal ?? PungutColors.muted,
                ),
              ),
            ),
            CircleAvatar(
              backgroundColor: PungutColors.softGreen,
              foregroundImage: avatar != null ? NetworkImage(avatar) : null,
              child: Text(entry.initials, style: const TextStyle(color: PungutColors.green)),
            ),
          ],
        ),
        title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${entry.cleanups} kontribusi · ${entry.impactKg.toStringAsFixed(1)} kg'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.points}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: PungutColors.green,
              ),
            ),
            const Text('poin', style: TextStyle(fontSize: 11, color: PungutColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 48, color: PungutColors.muted),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
