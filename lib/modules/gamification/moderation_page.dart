import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'badges_page.dart';
import 'models.dart';

/// Modul 5 - Moderasi laporan (khusus admin, aksesnya dicek di server).
/// Data: GET /api/gamification/admin/moderation/?status=...&sort=...
class ModerationPage extends StatefulWidget {
  const ModerationPage({super.key});

  @override
  State<ModerationPage> createState() => _ModerationPageState();
}

class _ModerationPageState extends State<ModerationPage> {
  static const _path = '/api/gamification/admin/moderation/';
  static const _tabs = {
    'pending': 'Menunggu',
    'high': 'Mendesak',
    'rejected': 'Ditolak',
    'resolved': 'Terverifikasi',
  };

  String _status = 'pending';
  String _sort = 'oldest';
  ModerationQueue? _data;
  String? _error;
  int? _busyId;
  int _latestRequest = 0;

  ApiClient get _api => context.read<Session>().api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_latestRequest;
    setState(() => _error = null);
    try {
      final json = await _api.get(_path, query: {'status': _status, 'sort': _sort});
      if (!mounted || request != _latestRequest) return;
      setState(() => _data = ModerationQueue.fromJson(json as Map<String, dynamic>));
    } on ApiException catch (e) {
      if (!mounted || request != _latestRequest) return;
      setState(() => _error = e.message);
    }
  }

  void _change({String? status, String? sort}) {
    setState(() {
      _status = status ?? _status;
      _sort = sort ?? _sort;
    });
    _load();
  }

  Future<void> _verify(ModerationReport report) async {
    final weight = await showDialog<String>(
      context: context,
      builder: (_) => _WeightDialog(report: report),
    );
    if (weight != null) await _decide(report, 'verify', {'collected_weight_kg': weight});
  }

  Future<void> _reject(ModerationReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tolak LP-${report.id}?'),
        content: const Text('Pelapor bisa menerima notifikasi bahwa laporannya ditolak.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tolak laporan'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _decide(report, 'reject');
  }

  Future<void> _decide(ModerationReport report, String decision, [Object? body]) async {
    if (!mounted || _busyId != null) return;
    setState(() => _busyId = report.id);
    var reload = true;
    String message;
    try {
      final json = await _api.post('$_path${report.id}/$decision/', body: body);
      message = (json as Map<String, dynamic>)['detail'] as String;
    } on ApiException catch (e) {
      // 404: laporan sudah ditinjau admin lain, jadi daftarnya perlu dimuat ulang.
      reload = e.statusCode == 404;
      message = reload ? 'Laporan ini sudah ditinjau atau tidak tersedia.' : e.message;
    }
    if (!mounted) return;
    setState(() => _busyId = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    if (reload) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final oldest = _sort == 'oldest';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderasi Laporan'),
        actions: [
          TextButton.icon(
            onPressed: () => _change(sort: oldest ? 'newest' : 'oldest'),
            icon: const Icon(Icons.swap_vert),
            label: Text(oldest ? 'Terlama' : 'Terbaru'),
          ),
        ],
      ),
      body: Column(
        children: [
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
                        _data == null ? tab.value : '${tab.value} (${_data!.counts[tab.key] ?? 0})',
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
  }

  Widget _body() {
    if (_error != null) return ErrorRetry(message: _error!, onRetry: _load);
    final data = _data;
    if (data == null || data.status != _status || data.sort != _sort) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Rata-rata menunggu: ${data.averageAge} · Ditinjau hari ini: ${data.reviewedToday}',
            style: const TextStyle(color: PungutColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          if (data.reports.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Text('Tidak ada laporan di kategori ini.', textAlign: TextAlign.center),
            ),
          for (final report in data.reports) _card(report, data.isQueue),
        ],
      ),
    );
  }

  Widget _card(ModerationReport report, bool isQueue) {
    final weight = report.weightKg;
    final photo = report.photoUrl;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${report.categoryLabel} · ${report.urgencyLabel}',
              style: TextStyle(
                color: report.urgency == 'high' ? PungutColors.orange : PungutColors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(report.title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              'LP-${report.id} · oleh ${report.reporter} · '
              '${report.createdAt.day}/${report.createdAt.month}/${report.createdAt.year}',
              style: const TextStyle(color: PungutColors.muted, fontSize: 12),
            ),
            if (photo != null) ...[
              const SizedBox(height: 12),
              Image.network(
                AppConfig.absoluteUrl(photo),
                height: 200,
                width: double.infinity,
                fit: BoxFit.contain,
                semanticLabel: 'Foto bukti LP-${report.id}',
                // CORS server hanya untuk /api/, jadi di browser foto butuh elemen <img>.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                errorBuilder: (_, _, _) => const Text('Foto bukti tidak bisa dimuat.'),
              ),
            ],
            if (report.note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(report.note),
            ],
            const SizedBox(height: 12),
            Text(
              [
                weight == null ? 'Berat belum diisi' : '${weight.toStringAsFixed(2)} kg terkumpul',
                if (report.locationName.isNotEmpty) report.locationName,
              ].join(' · '),
            ),
            if (isQueue) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _busyId == null ? () => _reject(report) : null,
                    child: const Text('Tolak'),
                  ),
                  FilledButton(
                    onPressed: _busyId == null ? () => _verify(report) : null,
                    child: Text(_busyId == report.id ? 'Memproses...' : 'Verifikasi'),
                  ),
                ],
              ),
            ] else if (report.reviewedBy != null)
              Text(
                'Ditinjau oleh ${report.reviewedBy}',
                style: const TextStyle(color: PungutColors.muted, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}

/// Konfirmasi (atau koreksi) berat sampah; mengembalikan null kalau dibatalkan.
class _WeightDialog extends StatefulWidget {
  const _WeightDialog({required this.report});

  final ModerationReport report;

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  final _form = GlobalKey<FormState>();
  late String _weight = widget.report.weightKg?.toStringAsFixed(2) ?? '';

  String get _normalized => _weight.trim().replaceAll(',', '.');

  // Batas lengkapnya (mis. 2 angka di belakang koma) tetap dicek server.
  String? _validate(String? _) {
    final value = double.tryParse(_normalized);
    return value == null || !(value >= 0.01 && value <= 5000) ? 'Isi berat 0,01 sampai 5000 kg.' : null;
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.pop(context, _normalized);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Verifikasi LP-${widget.report.id}?'),
        content: Form(
          key: _form,
          child: TextFormField(
            initialValue: _weight,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Berat sampah (kg)'),
            onChanged: (value) => _weight = value,
            validator: _validate,
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(onPressed: _submit, child: const Text('Simpan verifikasi')),
        ],
      );
}
