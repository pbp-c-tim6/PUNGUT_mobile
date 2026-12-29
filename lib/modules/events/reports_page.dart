import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'event_ui.dart';
import 'models.dart';
import 'report_detail_page.dart';
import 'report_form_page.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _search = TextEditingController();
  List<LocationReport> _reports = const [];
  int _total = 0;
  int _uncleaned = 0;
  int _cleaned = 0;
  String _category = '';
  String _cleanupStatus = '';
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<Session>().api;
      final results = await Future.wait([
        api.get('/api/events/reports/'),
        api.get('/api/events/reports/stats/'),
      ]);
      final reports = LocationReport.listFromJson(results[0]);
      final stats = results[1] as Map;
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _total = _number(stats['total_reports']);
        _uncleaned = _number(stats['uncleaned_reports']);
        _cleaned = _number(stats['cleaned_reports']);
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Laporan belum dapat dimuat. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<LocationReport> get _visibleReports {
    final search = _search.text.trim().toLowerCase();
    return _reports.where((report) {
      final categoryMatches = _category.isEmpty || report.category == _category;
      final statusMatches =
          _cleanupStatus.isEmpty || report.cleanupStatus == _cleanupStatus;
      final textMatches =
          search.isEmpty ||
          '${report.title} ${report.locationName} ${report.description} ${report.reporterDisplayName}'
              .toLowerCase()
              .contains(search);
      return categoryMatches && statusMatches && textMatches;
    }).toList();
  }

  void _selectCategory(String value) => setState(() => _category = value);

  Future<void> _create() async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const ReportFormPage()));
    if (saved == true) _load();
  }

  Future<void> _open(LocationReport report) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReportDetailPage(reportId: report.id)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<Session>().isLoggedIn;
    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final listHeight = height.isFinite
                ? (height * .4).clamp(100.0, 144.0)
                : 144.0;
            final headerHeight = height.isFinite
                ? (height - listHeight).clamp(0.0, 320.0)
                : 300.0;
            return Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: headerHeight),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  label: 'Total laporan',
                                  value: _total,
                                  icon: Icons.pin_drop_outlined,
                                  accent: PungutVisual.evergreen,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _StatCard(
                                  label: 'Belum bersih',
                                  value: _uncleaned,
                                  icon: Icons.cleaning_services_outlined,
                                  accent: const Color(0xFFD98248),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _StatCard(
                                  label: 'Sudah bersih',
                                  value: _cleaned,
                                  icon: Icons.check_circle_outline,
                                  accent: PungutVisual.leaf,
                                ),
                              ),
                            ],
                          ),
                          if (!loggedIn) ...[
                            const SizedBox(height: 9),
                            const _ReportNote(
                              'Login melalui tab Profil untuk membuat atau mengelola laporan.',
                            ),
                          ],
                          const SizedBox(height: 9),
                          TextField(
                            controller: _search,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Cari laporan atau lokasi',
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 44,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      _ReportFilter(
                                        label: 'Semua',
                                        value: '',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                      const SizedBox(width: 7),
                                      _ReportFilter(
                                        label: 'Umum',
                                        value: 'mixed',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                      const SizedBox(width: 7),
                                      _ReportFilter(
                                        label: 'Plastik',
                                        value: 'plastic',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                      const SizedBox(width: 7),
                                      _ReportFilter(
                                        label: 'Berbahaya',
                                        value: 'hazardous',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                      const SizedBox(width: 7),
                                      _ReportFilter(
                                        label: 'Sungai / pantai',
                                        value: 'waterway',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                      const SizedBox(width: 7),
                                      _ReportFilter(
                                        label: 'Organik',
                                        value: 'organic',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                      const SizedBox(width: 7),
                                      _ReportFilter(
                                        label: 'Lainnya',
                                        value: 'other',
                                        selected: _category,
                                        onTap: _selectCategory,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              PopupMenuButton<String>(
                                tooltip: 'Filter status laporan',
                                onSelected: (value) =>
                                    setState(() => _cleanupStatus = value),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: '',
                                    child: Text('Semua status'),
                                  ),
                                  PopupMenuItem(
                                    value: 'reported',
                                    child: Text('Belum dibersihkan'),
                                  ),
                                  PopupMenuItem(
                                    value: 'cleaned',
                                    child: Text('Sudah dibersihkan'),
                                  ),
                                ],
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _cleanupStatus.isEmpty
                                        ? PungutVisual.ivory
                                        : PungutVisual.leaf,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: _cleanupStatus.isEmpty
                                          ? PungutVisual.line
                                          : PungutVisual.evergreen,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _cleanupStatus == 'reported'
                                            ? 'Belum bersih'
                                            : _cleanupStatus == 'cleaned'
                                            ? 'Sudah bersih'
                                            : 'Status',
                                        style: TextStyle(
                                          color: _cleanupStatus.isEmpty
                                              ? PungutVisual.evergreen
                                              : Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        Icons.expand_more_rounded,
                                        size: 17,
                                        color: _cleanupStatus.isEmpty
                                            ? PungutVisual.evergreen
                                            : Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(child: _list()),
              ],
            );
          },
        ),
        if (loggedIn)
          Positioned(
            right: 18,
            bottom: 18,
            child: FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Buat laporan'),
            ),
          ),
      ],
    );
  }

  Widget _list() {
    if (_loading && _reports.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _reports.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _ListState(
            icon: Icons.cloud_off_outlined,
            message: _error!,
            action: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }
    final reports = _visibleReports;
    if (reports.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 95),
            _ListState(
              icon: Icons.location_searching,
              message: 'Belum ada laporan yang sesuai. Laporkan lokasi yang perlu aksi bersih.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 98),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: reports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _ReportCard(
          report: reports[index],
          onTap: () => _open(reports[index]),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    height: 83,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(accent, Colors.white, .84)!,
          Color.lerp(accent, PungutVisual.ivory, .64)!,
        ],
      ),
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: accent.withValues(alpha: .16)),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: .08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .8),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: accent, size: 17),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$value',
                style: TextStyle(
                  color: PungutVisual.forest,
                  fontSize: 19,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  color: PungutVisual.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReportFilter extends StatelessWidget {
  const _ReportFilter({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String value;
  final String selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => PungutChoiceChip(
    label: label,
    selected: value == selected,
    onTap: () => onTap(value),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final LocationReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 4,
    shadowColor: PungutVisual.evergreen.withValues(alpha: .12),
    color: PungutVisual.ivory,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ReportThumb(
              path: report.photoFile ?? report.photo,
              category: report.category,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      PungutBadge(
                        report.categoryLabel,
                        icon: Icons.recycling_outlined,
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
                            : PungutColors.background,
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: PungutColors.ink,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    report.locationName.isEmpty
                        ? 'Lokasi belum dicantumkan'
                        : report.locationName,
                    style: const TextStyle(color: PungutColors.muted),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      PungutBadge(
                        report.cleanupStatusLabel,
                        icon: report.cleanupStatus == 'cleaned'
                            ? Icons.check_circle_outline
                            : Icons.cleaning_services_outlined,
                        background: report.cleanupStatus == 'cleaned'
                            ? const Color(0xFFDDF0D4)
                            : const Color(0xFFFFE8C7),
                      ),
                      PungutBadge(
                        report.verificationStatusLabel,
                        icon: Icons.verified_outlined,
                        color: report.verificationStatus == 'rejected'
                            ? const Color(0xFFB84F31)
                            : PungutVisual.leaf,
                        background: report.verificationStatus == 'rejected'
                            ? const Color(0xFFFFEEE8)
                            : const Color(0xFFEEF3EC),
                      ),
                    ],
                  ),
                  if (report.collectedWeightKg != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${report.collectedWeightKg!.toStringAsFixed(2)} kg${report.isVerifiedContribution ? ' · terverifikasi' : ' · menunggu verifikasi'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: PungutColors.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    'Pelapor ${report.reporterDisplayName}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: PungutColors.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text(
                        'Lihat laporan',
                        style: TextStyle(
                          color: PungutVisual.evergreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: PungutVisual.evergreen,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReportThumb extends StatelessWidget {
  const _ReportThumb({required this.path, required this.category});

  final String? path;
  final String category;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 120,
      child: PungutCoverVisual(
        imageUrl: path == null ? null : AppConfig.absoluteUrl(path!),
        category: category,
        height: 120,
        borderRadius: BorderRadius.circular(15),
      ),
    );
  }
}

class _ReportNote extends StatelessWidget {
  const _ReportNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF3EC),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: PungutColors.line),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 17,
          color: PungutColors.green,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: PungutColors.deepGreen,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ListState extends StatelessWidget {
  const _ListState({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => PungutEmptyState(
    icon: icon,
    title: 'Laporan lokasi',
    message: message,
    action: action,
  );
}

int _number(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;
