import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'badges_page.dart';
import 'content_page.dart';
import 'models.dart';
import 'moderation_page.dart';
import 'users_page.dart';

/// Modul 5 - Dashboard admin (aksesnya dicek di server).
/// Data: GET /api/gamification/admin/summary/
///       POST /api/gamification/admin/export-link/ (tombol Export, dibuka di browser)
class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  AdminSummary? _data;
  String? _error;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final json = await context.read<Session>().api.get('/api/gamification/admin/summary/');
      if (!mounted) return;
      setState(() => _data = AdminSummary.fromJson(json as Map<String, dynamic>));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  Future<void> _openModeration() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ModerationPage()));
    if (mounted) await _load();
  }

  /// Sama seperti tombol "Export report" di web: unduh CSV semua laporan lewat browser.
  Future<void> _export() async {
    setState(() => _exporting = true);
    String? error;
    try {
      final json = await context.read<Session>().api.post('/api/gamification/admin/export-link/')
          as Map<String, dynamic>;
      final opened = await launchUrl(
        Uri.parse(AppConfig.absoluteUrl(json['url'] as String)),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) error = 'Browser tidak bisa dibuka untuk mengunduh laporan.';
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() => _exporting = false);
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  Widget _stat(String label, String value, String note) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: PungutColors.muted, fontSize: 12)),
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                Text(note, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ),
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _bar(AdminCount row, int max) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(
                row.label,
                style: row.isToday ? const TextStyle(fontWeight: FontWeight.bold) : null,
              ),
            ),
            Expanded(
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: max == 0 ? 0 : row.count / max,
                  minHeight: 8,
                  backgroundColor: PungutColors.softGreen,
                ),
              ),
            ),
            SizedBox(
              width: row.percent == null ? 40 : 72,
              child: Text(
                row.percent == null ? '${row.count}' : '${row.count} · ${row.percent}%',
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Dashboard Admin'),
          actions: [
            TextButton.icon(
              onPressed: _exporting ? null : _export,
              icon: const Icon(Icons.download_outlined),
              label: Text(_exporting ? 'Menyiapkan...' : 'Export'),
            ),
          ],
        ),
        body: _body(),
      );

  Widget _body() {
    if (_error != null) return ErrorRetry(message: _error!, onRetry: _load);
    final data = _data;
    if (data == null) return const Center(child: CircularProgressIndicator());
    final peak = data.week.fold(0, (max, day) => day.count > max ? day.count : max);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _stat('Anggota aktif', '${data.activeMembers}', '${data.newMembers} baru bulan ini'),
              _stat('Laporan terbuka', '${data.openReports}', '${data.newReports} masuk bulan ini'),
            ],
          ),
          Row(
            children: [
              _stat('Event mendatang', '${data.upcomingEvents}', '${data.newEvents} dibuat bulan ini'),
              _stat('Terselesaikan', '${data.resolutionRate}%', 'dari ${data.totalReports} laporan'),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _openModeration,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Moderasi laporan'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UsersPage())),
                  icon: const Icon(Icons.manage_accounts_outlined),
                  label: const Text('Pengguna'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContentPage())),
                  icon: const Icon(Icons.article_outlined),
                  label: const Text('Konten'),
                ),
              ),
            ],
          ),
          _title('Aktivitas Pembersihan (7 hari terakhir)'),
          for (final day in data.week) _bar(day, peak),
          _title('Status Laporan'),
          for (final row in data.reportStatus) _bar(row, data.totalReports),
          _title('Perlu ditinjau'),
          if (data.attention.isEmpty) const Text('Tidak ada laporan yang menunggu verifikasi.'),
          for (final report in data.attention)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(report.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [
                    'LP-${report.id}',
                    report.urgencyLabel,
                    if (report.weightKg != null) '${report.weightKg!.toStringAsFixed(2)} kg',
                    'oleh ${report.reporter}',
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openModeration,
              ),
            ),
        ],
      ),
    );
  }
}
