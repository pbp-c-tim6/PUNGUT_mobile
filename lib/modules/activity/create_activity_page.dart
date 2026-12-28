import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/location_autocomplete_field.dart';
import '../maps/maps_page.dart';

/// Modul 4 - Form buat aktivitas baru (POST /api/activity/create/).
class CreateActivityPage extends StatefulWidget {
  const CreateActivityPage({super.key});

  @override
  State<CreateActivityPage> createState() => _CreateActivityPageState();
}

class _CreateActivityPageState extends State<CreateActivityPage> {
  static const _maxPhotoBytes = 5 * 1024 * 1024;
  static const _allowedExts = {'jpg', 'jpeg', 'png'};

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();
  final _duration = TextEditingController(text: '30');
  final _waste = TextEditingController(text: '0');
  final _volunteers = TextEditingController(text: '1');
  final _distance = TextEditingController(text: '0');
  final _picker = ImagePicker();

  Uint8List? _photoBytes;
  String? _photoName;
  bool _submitting = false;
  String? _error;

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
          : '${selection.latitude.toStringAsFixed(5)}, ${selection.longitude.toStringAsFixed(5)}';
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    _duration.dispose();
    _waste.dispose();
    _volunteers.dispose();
    _distance.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    final ext = picked.name.split('.').last.toLowerCase();
    if (!_allowedExts.contains(ext)) {
      if (mounted) {
        setState(() => _error = 'Pilih foto berformat JPG, JPEG, atau PNG.');
      }
      return;
    }

    final bytes = await picked.readAsBytes();
    if (bytes.length > _maxPhotoBytes) {
      if (mounted) {
        setState(() => _error = 'Foto kegiatan maksimal berukuran 5 MB.');
      }
      return;
    }

    if (mounted) {
      setState(() {
        _photoBytes = bytes;
        _photoName = picked.name;
        _error = null;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final fields = {
      'title': _title.text.trim(),
      'location': _location.text.trim().isEmpty
          ? 'Greenway Trail'
          : _location.text.trim(),
      'description': _description.text.trim(),
      'duration_minutes': _duration.text.trim(),
      'waste_collected': (double.tryParse(_waste.text.trim()) ?? 0.0).toString(),
      'volunteers_count': (int.tryParse(_volunteers.text.trim()) ?? 1).toString(),
      'distance_covered': (double.tryParse(_distance.text.trim()) ?? 0.0).toString(),
    };

    try {
      final api = context.read<Session>().api;
      if (_photoBytes != null && _photoName != null) {
        await api.multipart(
          '/api/activity/create/',
          fields: fields,
          files: [
            http.MultipartFile.fromBytes(
              'photo_file',
              _photoBytes!,
              filename: _photoName,
            ),
          ],
        );
      } else {
        await api.post(
          '/api/activity/create/',
          body: {
            'title': fields['title'],
            'location': fields['location'],
            'description': fields['description'],
            'duration_minutes': int.parse(_duration.text.trim()),
            'waste_collected': double.tryParse(_waste.text.trim()) ?? 0.0,
            'volunteers_count': int.tryParse(_volunteers.text.trim()) ?? 1,
            'distance_covered': double.tryParse(_distance.text.trim()) ?? 0.0,
          },
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Aktivitas')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Bagikan aksi bersih-bersihmu',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'Catat durasi, lokasi, foto, dan perkiraan sampah yang berhasil dikumpulkan.',
                style: TextStyle(color: PungutColors.muted),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Judul Kegiatan',
                  hintText: 'Contoh: Bersih-bersih Taman Kota',
                ),
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              LocationAutocompleteField(
                controller: _location,
                decoration: const InputDecoration(
                  labelText: 'Lokasi',
                  hintText: 'Contoh: Taman Suropati, Jakarta',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 9),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _pickLocation,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Pilih titik di peta'),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  hintText: 'Ceritakan aksi clean-up kamu...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Foto Kegiatan',
                style: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: PungutColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (_photoBytes != null)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        _photoBytes!,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filled(
                        tooltip: 'Hapus foto',
                        onPressed: () => setState(() {
                          _photoBytes = null;
                          _photoName = null;
                        }),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                  decoration: BoxDecoration(
                    color: PungutColors.softGreen,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: PungutColors.line),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 32,
                        color: PungutColors.green,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Unggah Foto Kegiatan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: PungutColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'JPG, JPEG, PNG, maks. 5 MB',
                        style: TextStyle(fontSize: 12, color: PungutColors.muted),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _pickPhoto,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: PungutColors.ink,
                          side: const BorderSide(color: PungutColors.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Pilih Foto'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Metrik Clean-Up',
                style: text.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: PungutColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _duration,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Durasi (menit)',
                        prefixIcon: Icon(Icons.timer_outlined),
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1) return 'Minimal 1 menit';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _waste,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Sampah (kg)',
                        prefixIcon: Icon(Icons.delete_outline),
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        if (n == null || n < 0) return 'Minimal 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _volunteers,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Relawan',
                        prefixIcon: Icon(Icons.group_outlined),
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1) return 'Minimal 1';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _distance,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Jangkauan (km)',
                        prefixIcon: Icon(Icons.route_outlined),
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        if (n == null || n < 0) return 'Minimal 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: PungutColors.deepGreen,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Buat Aktivitas'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
