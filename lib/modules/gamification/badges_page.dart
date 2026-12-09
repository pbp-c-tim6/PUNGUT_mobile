import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'models.dart';

/// Data: GET /api/gamification/badges/
class BadgesPage extends StatelessWidget {
  const BadgesPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Lencana')),
        body: const BadgesView(),
      );
}

class BadgesView extends StatefulWidget {
  const BadgesView({super.key});

  @override
  State<BadgesView> createState() => _BadgesViewState();
}

class _BadgesViewState extends State<BadgesView> {
  BadgeOverview? _data;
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
      final json = await context.read<Session>().api.get('/api/gamification/badges/');
      if (!mounted) return;
      setState(() => _data = BadgeOverview.fromJson(json as Map<String, dynamic>));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (_loading && data == null) return const Center(child: CircularProgressIndicator());
    if (_error != null && data == null) {
      return ErrorRetry(message: _error!, onRetry: _load);
    }
    final next = data!.nextBadge;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${data.earnedCount} dari ${data.totalCount} lencana diperoleh',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: data.totalCount == 0 ? 0 : data.earnedCount / data.totalCount,
          ),
          const SizedBox(height: 16),
          StreakCard(streak: data.streak),
          if (next != null) ...[
            const SizedBox(height: 16),
            Text('Berikutnya', style: Theme.of(context).textTheme.titleSmall),
            BadgeTile(badge: next),
          ],
          const SizedBox(height: 16),
          Text('Semua lencana', style: Theme.of(context).textTheme.titleSmall),
          for (final badge in data.badges) BadgeTile(badge: badge),
        ],
      ),
    );
  }
}

class BadgeTile extends StatelessWidget {
  const BadgeTile({super.key, required this.badge});

  final BadgeInfo badge;

  String get _status {
    if (badge.earned) return 'Diperoleh';
    final current = badge.current;
    if (current == null) return 'Segera hadir';
    if (badge.unit == null) return 'Belum tercapai';
    final shown = current == current.roundToDouble()
        ? current.toStringAsFixed(0)
        : current.toStringAsFixed(1);
    return '$shown / ${badge.target} ${badge.unit}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: Icon(
          badge.earned ? Icons.verified : Icons.lock_outline,
          color: badge.earned ? PungutColors.green : PungutColors.muted,
        ),
        title: Text(badge.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(badge.description),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: badge.progress),
            const SizedBox(height: 4),
            Text(_status, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.streak});

  final StreakInfo streak;

  String get _value {
    if (streak.current > 0) return '${streak.current} minggu';
    if (streak.building > 0) return 'Membangun ${streak.building}/${streak.minWeeks}';
    return 'Belum aktif';
  }

  String? get _stage {
    if (streak.stageLabel.isEmpty) return null;
    return streak.nextLabel.isEmpty
        ? '${streak.stageLabel} · tahap tertinggi'
        : '${streak.stageLabel} · ${streak.weeksToNext} minggu lagi jadi ${streak.nextLabel}';
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    return Card(
      color: PungutColors.softGreen,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Streak mingguan', style: TextStyle(color: PungutColors.muted, fontSize: 12)),
            Text(_value, style: Theme.of(context).textTheme.titleLarge),
            if (stage != null) Text(stage),
            Text('Terpanjang: ${streak.longest > 0 ? '${streak.longest} minggu' : '-'}'),
            if (streak.current > 0)
              Text(
                streak.activeThisWeek
                    ? 'Minggu ini sudah tercatat. Lanjutkan minggu depan!'
                    : 'Belum ada clean-up minggu ini. Lakukan sebelum Minggu berakhir.',
              ),
          ],
        ),
      ),
    );
  }
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48, color: PungutColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
