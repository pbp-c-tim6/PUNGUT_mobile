import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'event_ui.dart';
import 'location_picker_page.dart';
import 'models.dart';
import 'report_form_page.dart';

class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({super.key, required this.reportId});

  final int reportId;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  LocationReport? _report;
  String? _error;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<Session>().api.get(
        '/api/events/reports/${widget.reportId}/',
      );
      if (mounted) setState(() => _report = LocationReport.fromJson(data));
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Detail laporan belum dapat dimuat.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final report = _report;
    if (report == null) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReportFormPage(report: report)),
    );
    if (saved == true) _load();
  }

  Future<void> _delete() async {
    final report = _report;
    if (report == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus laporan?'),
        content: const Text('Laporan ini akan dihapus dari daftar komunitas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _working = true);
    try {
      await context.read<Session>().api.delete(
        '/api/events/reports/${report.id}/',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Laporan dihapus.')));
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail laporan')),
      body: _loading && report == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && report == null
          ? _Message(
              message: _error!,
              action: TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            )
          : report == null
          ? const _Message(message: 'Laporan tidak ditemukan.')
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                children: [
                  _ReportHero(report: report),
                  const SizedBox(height: 10),
                  _InfoCard(
                    children: [
                      _Info(
                        Icons.location_on_outlined,
                        report.locationName.isEmpty
                            ? 'Lokasi belum dicantumkan'
                            : report.locationName,
                      ),
                      _Info(
                        Icons.person_outline,
                        'Dilaporkan oleh ${report.reporterDisplayName}',
                      ),
                      _Info(
                        Icons.cleaning_services_outlined,
                        report.cleanupStatusLabel,
                      ),
                      _Info(
                        Icons.verified_outlined,
                        'Verifikasi: ${report.verificationStatusLabel}',
                      ),
                      if (report.createdAt != null)
                        _Info(
                          Icons.calendar_month_outlined,
                          _date(report.createdAt!),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Section(
                    title: 'Kondisi lokasi',
                    icon: Icons.description_outlined,
                    child: Text(
                      report.description.isEmpty
                          ? 'Belum ada deskripsi tambahan.'
                          : report.description,
                      style: const TextStyle(height: 1.5),
                    ),
                  ),
                  if (report.latitude != null && report.longitude != null) ...[
                    const SizedBox(height: 10),
                    _Section(
                      title: 'Koordinat',
                      icon: Icons.location_on_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            '${report.latitude}, ${report.longitude}',
                          ),
                          const SizedBox(height: 9),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LocationPickerPage(
                                  initialLatitude: report.latitude,
                                  initialLongitude: report.longitude,
                                  initialName: report.locationName,
                                  readOnly: true,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('Lihat lokasi di peta'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (report.collectedWeightKg != null) ...[
                    const SizedBox(height: 10),
                    _Section(
                      title: 'Hasil pengumpulan',
                      icon: Icons.scale_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${report.collectedWeightKg!.toStringAsFixed(2)} kg',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.isVerifiedContribution
                                ? 'Kontribusi terverifikasi dan dapat dihitung.'
                                : report.verificationStatus == 'rejected'
                                ? 'Kontribusi ditolak dan tidak dihitung.'
                                : 'Kontribusi menunggu verifikasi admin.',
                            style: const TextStyle(color: PungutColors.muted),
                          ),
                          if (report.cleanupNotes.isNotEmpty) ...[
                            const SizedBox(height: 9),
                            Text(report.cleanupNotes),
                          ],
                        ],
                      ),
                    ),
                  ] else if (report.cleanupStatus == 'cleaned') ...[
                    const SizedBox(height: 10),
                    const _Section(
                      title: 'Hasil pengumpulan',
                      icon: Icons.scale_outlined,
                      child: Text(
                        'Clean-up sudah dilakukan, tetapi berat sampah belum dicatat.',
                      ),
                    ),
                  ],
                  if (report.isOwner) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _working ? null : _edit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit laporan'),
                    ),
                    if (report.verificationStatus != 'verified') ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _working ? null : _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus laporan'),
                      ),
                    ] else
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Laporan terverifikasi tidak dapat dihapus. Perubahan akan meminta verifikasi ulang.',
                          style: TextStyle(
                            color: PungutColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: PungutColors.orange),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ReportHero extends StatelessWidget {
  const _ReportHero({required this.report});

  final LocationReport report;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(25),
    child: SizedBox(
      height: 306,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _EvidenceImage(
            path: report.photoFile ?? report.photo,
            category: report.category,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Colors.transparent,
                  Color(0xD0000000),
                ],
                stops: [0, .35, 1],
              ),
            ),
          ),
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                PungutBadge(
                  report.categoryLabel,
                  icon: Icons.recycling_outlined,
                  background: Colors.white.withValues(alpha: .95),
                ),
                PungutBadge(
                  report.urgencyLabel,
                  icon: report.urgency == 'high'
                      ? Icons.priority_high_rounded
                      : Icons.schedule_rounded,
                  color: report.urgency == 'high'
                      ? const Color(0xFFB84F31)
                      : PungutVisual.evergreen,
                  background: report.urgency == 'high'
                      ? const Color(0xFFFFEEE8)
                      : Colors.white.withValues(alpha: .95),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 18,
            left: 18,
            right: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                PungutBadge(
                  report.verificationStatusLabel,
                  icon: Icons.verified_outlined,
                  color: PungutColors.deepGreen,
                  background: Colors.white.withValues(alpha: .94),
                ),
                const SizedBox(height: 8),
                Text(
                  report.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontFamily: 'serif',
                    fontSize: 26,
                    height: 1.08,
                    fontWeight: FontWeight.w700,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 7),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EvidenceImage extends StatelessWidget {
  const _EvidenceImage({required this.path, required this.category});

  final String? path;
  final String category;

  @override
  Widget build(BuildContext context) {
    return PungutCoverVisual(
      imageUrl: path == null || path!.isEmpty
          ? null
          : AppConfig.absoluteUrl(path!),
      category: category,
      height: 306,
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 4,
    shadowColor: PungutVisual.evergreen.withValues(alpha: .1),
    color: PungutVisual.ivory,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 18),
            children[i],
          ],
        ],
      ),
    ),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: PungutVisual.leaf),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
    ],
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 3,
    shadowColor: PungutVisual.evergreen.withValues(alpha: .08),
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: const BoxDecoration(
                  color: PungutVisual.mint,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 17, color: PungutVisual.evergreen),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: PungutVisual.forest,
                  fontFamily: 'serif',
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          child,
        ],
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => PungutEmptyState(
    icon: Icons.location_searching,
    title: 'Laporan lokasi',
    message: message,
    action: action,
  );
}

String _date(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} · ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
