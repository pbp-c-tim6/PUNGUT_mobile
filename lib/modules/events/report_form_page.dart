import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/location_autocomplete_field.dart';
import '../maps/maps_page.dart';
import 'event_ui.dart';
import 'image_upload_service.dart';
import 'models.dart';

class ReportFormPage extends StatefulWidget {
  const ReportFormPage({super.key, this.report});

  final LocationReport? report;

  @override
  State<ReportFormPage> createState() => _ReportFormPageState();
}

class _ReportFormPageState extends State<ReportFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _weight = TextEditingController();
  final _notes = TextEditingController();
  late String _submissionKey;
  String _category = 'mixed';
  String _urgency = 'medium';
  String _cleanupStatus = 'reported';
  PreparedUploadImage? _photo;
  bool _preparingPhoto = false;
  bool _removePhoto = false;
  bool _saving = false;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final report = widget.report;
    _submissionKey = (report?.submissionKey.isNotEmpty ?? false)
        ? report!.submissionKey
        : _newUuid();
    if (report == null) return;
    _title.text = report.title;
    _location.text = report.locationName;
    _description.text = report.description;
    _latitude.text = report.latitude?.toString() ?? '';
    _longitude.text = report.longitude?.toString() ?? '';
    _weight.text = report.collectedWeightKg?.toString() ?? '';
    _notes.text = report.cleanupNotes;
    _category = report.category;
    _urgency = report.urgency;
    _cleanupStatus = report.cleanupStatus;
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _weight.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_preparingPhoto || _saving) return;
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 84,
        maxWidth: 1800,
        maxHeight: 1800,
        requestFullMetadata: false,
      );
      if (photo == null || !mounted) return;
      setState(() {
        _preparingPhoto = true;
        _error = null;
      });
      final prepared = await ImageUploadService.prepare(photo);
      if (!mounted) return;
      setState(() {
        _photo = prepared;
        _removePhoto = false;
        _preparingPhoto = false;
      });
    } on ImageUploadException catch (error) {
      if (mounted) {
        setState(() {
          _preparingPhoto = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _preparingPhoto = false;
          _error = 'Foto belum dapat dipilih. Coba lagi.';
        });
      }
    }
  }

  Future<void> _pickLocation() async {
    final selection = await Navigator.of(context).push<MapLocationSelection>(
      MaterialPageRoute(
        builder: (mapContext) => MapsPage(
          onLocationSelected: (selection) =>
              Navigator.of(mapContext).pop<MapLocationSelection>(selection),
        ),
      ),
    );
    if (selection == null || !mounted) return;
    setState(() {
      final name = selection.name?.trim();
      _location.text = name?.isNotEmpty == true
          ? name!
          : 'Titik lokasi terpilih';
      _latitude.text = selection.latitude.toStringAsFixed(6);
      _longitude.text = selection.longitude.toStringAsFixed(6);
    });
  }

  Future<void> _save() async {
    if (_saving || _preparingPhoto) return;
    final api = context.read<Session>().api;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final lat = _latitude.text.trim();
    final lon = _longitude.text.trim();
    if (lat.isNotEmpty != lon.isNotEmpty) {
      setState(() => _error = 'Isi latitude dan longitude bersama-sama.');
      return;
    }
    setState(() => _saving = true);
    final weightText = _weight.text.trim().replaceAll(',', '.');
    final jsonFields = <String, Object?>{
      'title': _title.text.trim(),
      'location_name': _location.text.trim(),
      'description': _description.text.trim(),
      'category': _category,
      'urgency': _urgency,
      'latitude': lat.isEmpty ? null : lat,
      'longitude': lon.isEmpty ? null : lon,
      'cleanup_status': _cleanupStatus,
      'collected_weight_kg':
          _cleanupStatus == 'cleaned' && weightText.isNotEmpty
          ? weightText
          : null,
      'cleanup_notes': _notes.text.trim(),
      'submission_key': _submissionKey,
      if (_removePhoto) 'photo_file': null,
    };
    try {
      final report = widget.report;
      final path = report == null
          ? '/api/events/reports/'
          : '/api/events/reports/${report.id}/';
      if (_photo != null) {
        final fields = <String, String>{};
        for (final entry in jsonFields.entries) {
          fields[entry.key] = entry.value?.toString() ?? '';
        }
        await api.multipart(
          path,
          method: report == null ? 'POST' : 'PATCH',
          fields: fields,
          files: [
            http.MultipartFile.fromBytes(
              'photo_file',
              _photo!.bytes,
              filename: _photo!.fileName,
            ),
          ],
        );
      } else if (report == null) {
        await api.post(path, body: jsonFields);
      } else {
        await api.patch(path, body: jsonFields);
      }
      if (!mounted) return;
      setState(() => _submitted = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Laporan belum dapat disimpan. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _submitted
              ? 'Laporan berhasil'
              : report == null
              ? 'Buat laporan lokasi'
              : 'Edit laporan',
        ),
      ),
      body: _submitted
          ? SafeArea(
              child: PungutSuccessPanel(
                title: report == null
                    ? 'Laporanmu sudah terkirim!'
                    : 'Perubahan sudah tersimpan!',
                subtitle: report == null
                    ? '“${_title.text.trim()}” kini bisa dilihat komunitas. Terima kasih sudah menjaga lingkungan.'
                    : report.verificationStatus == 'verified'
                    ? 'Laporan diperbarui dan menunggu verifikasi admin kembali.'
                    : '“${_title.text.trim()}” sudah diperbarui.',
                buttonLabel: report == null
                    ? 'Kembali ke daftar laporan'
                    : 'Kembali ke detail laporan',
                onPressed: () => Navigator.of(context).pop(true),
                scene: PungutScene.report,
              ),
            )
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            PungutHeroCard(
              title: report == null
                  ? 'Laporkan titik yang perlu aksi'
                  : 'Perbarui laporan lokasi',
              subtitle: 'Tambahkan detail dan foto agar komunitas tahu bantuan apa yang dibutuhkan.',
              eyebrow: 'LAPORAN LOKASI',
              icon: Icons.location_on_outlined,
              compact: true,
              scene: PungutScene.report,
            ),
            const SizedBox(height: 14),
            if (report?.verificationStatus == 'verified')
              const _Note(
                'Jika laporan terverifikasi diubah, status kontribusinya kembali menunggu verifikasi admin.',
              ),
            if (_error != null) ...[
              _Note(_error!, error: true),
              const SizedBox(height: 12),
            ],
            PungutFormSection(
              title: 'Informasi laporan',
              subtitle: 'Jelaskan kondisi yang kamu lihat di lokasi.',
              icon: Icons.description_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PungutFieldLabel('Judul laporan', required: true),
                  TextFormField(
                    controller: _title,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Sampah menumpuk di tepi sungai',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Judul wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  const PungutFieldLabel(
                    'Deskripsi kondisi',
                    required: true,
                  ),
                  TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText:
                          'Jelaskan kondisi atau jenis sampah yang terlihat.',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Deskripsi wajib diisi.'
                        : null,
                  ),
                ],
              ),
            ),
            PungutFormSection(
              title: 'Lokasi & kategori',
              subtitle: 'Tandai area dan jenis sampah yang ditemukan.',
              icon: Icons.place_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PungutFieldLabel('Nama lokasi', required: true),
                  LocationAutocompleteField(
                    controller: _location,
                    maxLength: 255,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Pantai Ancol, Jakarta Utara',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    onSelected: (place) {
                      setState(() {
                        _latitude.text = place.latitude.toStringAsFixed(6);
                        _longitude.text = place.longitude.toStringAsFixed(6);
                      });
                    },
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Lokasi wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 13),
                  const PungutFieldLabel('Jenis sampah'),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.recycling_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'mixed',
                        child: Text('Sampah Umum'),
                      ),
                      DropdownMenuItem(
                        value: 'plastic',
                        child: Text('Sampah Plastik'),
                      ),
                      DropdownMenuItem(
                        value: 'hazardous',
                        child: Text('Berbahaya'),
                      ),
                      DropdownMenuItem(
                        value: 'waterway',
                        child: Text('Sungai / Pantai'),
                      ),
                      DropdownMenuItem(
                        value: 'organic',
                        child: Text('Organik'),
                      ),
                      DropdownMenuItem(value: 'other', child: Text('Lainnya')),
                    ],
                    onChanged: (value) =>
                        setState(() => _category = value ?? 'mixed'),
                  ),
                  const SizedBox(height: 14),
                  const PungutFieldLabel('Tingkat urgensi'),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'low', label: Text('Biasa')),
                      ButtonSegment(value: 'medium', label: Text('Segera')),
                      ButtonSegment(value: 'high', label: Text('Mendesak')),
                    ],
                    selected: {_urgency},
                    onSelectionChanged: (values) =>
                        setState(() => _urgency = values.first),
                  ),
                  const SizedBox(height: 9),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _pickLocation,
                      icon: const Icon(Icons.map_outlined),
                      label: Text(
                        _latitude.text.isEmpty
                            ? 'Pilih titik di peta'
                            : 'Ubah titik di peta',
                      ),
                    ),
                  ),
                  if (_latitude.text.isNotEmpty &&
                      _longitude.text.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Titik terpilih · ${_latitude.text}, ${_longitude.text}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: PungutColors.muted,
                      ),
                    ),
                  ],
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: const Text('Koordinat manual (lanjutan)'),
                    subtitle: const Text('Isi jika koordinat sudah diketahui'),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _coordinate(_latitude, 'Latitude', -90, 90),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: _coordinate(
                              _longitude,
                              'Longitude',
                              -180,
                              180,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PungutFormSection(
              title: 'Status pembersihan',
              subtitle: 'Perbarui status jika area sudah dibersihkan.',
              icon: Icons.cleaning_services_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: 'reported',
                        label: Text('Belum bersih'),
                      ),
                      ButtonSegment(
                        value: 'cleaned',
                        label: Text('Sudah bersih'),
                      ),
                    ],
                    selected: {_cleanupStatus},
                    onSelectionChanged: (values) => setState(() {
                      _cleanupStatus = values.first;
                      if (_cleanupStatus == 'reported') _weight.clear();
                    }),
                  ),
                  if (_cleanupStatus == 'cleaned') ...[
                    const SizedBox(height: 14),
                    const PungutFieldLabel('Berat sampah terkumpul (kg)'),
                    TextFormField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Contoh: 2.50',
                        prefixIcon: Icon(Icons.scale_outlined),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return null;
                        final number = double.tryParse(
                          text.replaceAll(',', '.'),
                        );
                        if (number == null || number <= 0) {
                          return 'Berat harus lebih besar dari 0.';
                        }
                        return null;
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 7),
                      child: Text(
                        'Catat berat sampah yang benar-benar dikumpulkan. Kontribusi masuk peringkat setelah diverifikasi.',
                        style: TextStyle(
                          fontSize: 12,
                          color: PungutColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    const PungutFieldLabel('Keterangan hasil (opsional)'),
                    TextFormField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PungutFormSection(
              title: 'Foto bukti',
              subtitle:
                  'Foto membantu komunitas mengenali kondisi di lapangan.',
              icon: Icons.photo_camera_back_outlined,
              child: _PhotoPicker(
                existingPath: report?.photoFile ?? report?.photo,
                pickedPhoto: _photo,
                preparing: _preparingPhoto,
                removed: _removePhoto,
                onPick: _pickPhoto,
                onRemove: () => setState(() {
                  _photo = null;
                  _removePhoto = true;
                }),
              ),
            ),
            FilledButton.icon(
              onPressed: _saving || _preparingPhoto ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(
                _saving
                    ? 'Menyimpan…'
                    : report == null
                    ? 'Kirim laporan'
                    : 'Simpan perubahan',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: PungutVisual.evergreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coordinate(
    TextEditingController controller,
    String label,
    double min,
    double max,
  ) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return null;
      final number = double.tryParse(text);
      if (number == null || number < min || number > max) {
        return 'Rentang $min sampai $max.';
      }
      return null;
    },
  );

}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.existingPath,
    required this.pickedPhoto,
    required this.preparing,
    required this.removed,
    required this.onPick,
    required this.onRemove,
  });

  final String? existingPath;
  final PreparedUploadImage? pickedPhoto;
  final bool preparing;
  final bool removed;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (preparing)
        const SizedBox(
          height: 185,
          child: Center(child: CircularProgressIndicator()),
        )
      else if (pickedPhoto != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            pickedPhoto!.bytes,
            height: 185,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        )
      else if (!removed && existingPath != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            AppConfig.absoluteUrl(existingPath!),
            height: 185,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const _NoPhoto(),
          ),
        )
      else
        const _NoPhoto(),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: preparing ? null : onPick,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Pilih foto bukti'),
          ),
          if (pickedPhoto != null || (existingPath != null && !removed))
            TextButton(
              onPressed: preparing ? null : onRemove,
              child: const Text('Hapus foto'),
            ),
        ],
      ),
      const Text(
        'JPG, PNG, atau WebP · foto otomatis diperkecil sebelum dikirim.',
        style: TextStyle(fontSize: 12, color: PungutColors.muted),
      ),
    ],
  );
}

class _NoPhoto extends StatelessWidget {
  const _NoPhoto();

  @override
  Widget build(BuildContext context) => Container(
    height: 142,
    decoration: BoxDecoration(
      color: PungutColors.background,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: PungutColors.line),
    ),
    child: const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.add_a_photo_outlined, color: PungutColors.green, size: 34),
          SizedBox(height: 8),
          Text(
            'Tambahkan foto kondisi lokasi',
            style: TextStyle(
              color: PungutColors.deepGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'JPG, PNG, atau WebP',
            style: TextStyle(color: PungutColors.muted, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: error ? const Color(0xFFFFF0EC) : const Color(0xFFEEF3EC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: error ? const Color(0xFFFFD7CA) : PungutColors.line,
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.error_outline_rounded : Icons.info_outline_rounded,
          color: error ? PungutColors.orange : PungutColors.green,
          size: 19,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: error ? PungutColors.orange : PungutColors.deepGreen,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

String _newUuid() {
  final random = Random.secure();
  final values = List<int>.generate(16, (_) => random.nextInt(256));
  values[6] = (values[6] & 0x0f) | 0x40;
  values[8] = (values[8] & 0x3f) | 0x80;
  final hex = values
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
