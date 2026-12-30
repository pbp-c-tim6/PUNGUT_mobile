import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../maps/maps_page.dart';
import 'event_ui.dart';
import 'image_upload_service.dart';
import 'models.dart';

class EventFormPage extends StatefulWidget {
  const EventFormPage({super.key, this.event});

  final CleanupEvent? event;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _quota = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  String _category = 'other';
  bool _draft = false;
  bool _saving = false;
  bool _preparingCover = false;
  bool _removeCover = false;
  bool _submitted = false;
  PreparedUploadImage? _cover;
  String? _error;
  String? _scheduleError;

  CleanupEvent? get _event => widget.event;
  bool get _restricted => _event?.lifecycleStatus == 'ongoing';

  @override
  void initState() {
    super.initState();
    final event = _event;
    if (event == null) {
      _quota.text = '10';
      return;
    }
    _title.text = event.title;
    _description.text = event.description;
    _location.text = event.locationName;
    _latitude.text = event.latitude?.toString() ?? '';
    _longitude.text = event.longitude?.toString() ?? '';
    _quota.text = event.quota.toString();
    _notes.text = event.organizerNotes;
    _start = event.eventDate?.toLocal();
    _end = event.eventEnd?.toLocal();
    _category = event.category;
    _draft = event.status == 'draft';
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _quota.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    if (_preparingCover || _saving) return;
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 84,
        maxWidth: 1800,
        maxHeight: 1800,
        requestFullMetadata: false,
      );
      if (image == null || !mounted) return;
      setState(() {
        _preparingCover = true;
        _error = null;
      });
      final prepared = await ImageUploadService.prepare(image);
      if (!mounted) return;
      setState(() {
        _cover = prepared;
        _removeCover = false;
        _preparingCover = false;
      });
    } on ImageUploadException catch (error) {
      if (mounted) {
        setState(() {
          _preparingCover = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _preparingCover = false;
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
      _latitude.text = selection.latitude.toString();
      _longitude.text = selection.longitude.toString();
    });
  }

  Future<void> _pickDate({required bool end}) async {
    if (end && _start == null) {
      setState(
        () => _scheduleError = 'Tentukan jadwal mulai sebelum jadwal selesai.',
      );
      return;
    }
    final now = DateTime.now();
    final selected = end ? _end : _start;
    final today = DateTime(now.year, now.month, now.day);
    final priorDate = selected ?? (end ? _start : null);
    final firstDate = priorDate != null && priorDate.isBefore(today)
        ? DateTime(priorDate.year, priorDate.month, priorDate.day)
        : today;
    final lastDate = DateTime(now.year + 5);
    final proposedDate =
        selected ?? (end ? _start : null) ?? now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: proposedDate.isBefore(firstDate)
          ? firstDate
          : proposedDate.isAfter(lastDate)
          ? lastDate
          : proposedDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: end ? 'Pilih tanggal selesai' : 'Pilih tanggal mulai',
    );
    if (date == null || !mounted) return;
    setState(() {
      _scheduleError = null;
      if (end) {
        _end = _withTime(date, _end);
      } else {
        _start = _withTime(date, _start);
        if (_end != null && !_sameDay(_start!, _end!)) _end = null;
      }
    });
  }

  Future<void> _pickTime({required bool end}) async {
    if (end && _start == null) {
      setState(
        () => _scheduleError = 'Tentukan jadwal mulai sebelum jadwal selesai.',
      );
      return;
    }
    final current = end ? _end : _start;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(current),
      helpText: end ? 'Pilih jam selesai' : 'Pilih jam mulai',
    );
    if (time == null || !mounted) return;
    setState(() {
      _scheduleError = null;
      final base = end
          ? (_start ?? DateTime.now())
          : (_start ?? DateTime.now());
      final selected = DateTime(
        base.year,
        base.month,
        base.day,
        time.hour,
        time.minute,
      );
      if (end) {
        _end = selected;
      } else {
        _start = selected;
        if (_end != null && !_sameDay(_start!, _end!)) _end = null;
      }
    });
  }

  Future<void> _submit() async {
    if (_saving || _preparingCover) return;
    final api = context.read<Session>().api;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _scheduleError = null;
    });
    if (!_formKey.currentState!.validate()) return;
    if (!_restricted && !_draft && _start == null) {
      setState(
        () => _scheduleError = 'Jadwal mulai wajib diisi untuk event publik.',
      );
      return;
    }
    if (!_restricted && !_draft && _description.text.trim().isEmpty) {
      setState(() => _error = 'Deskripsi wajib diisi untuk event publik.');
      return;
    }
    if (_start != null && _end != null && !_end!.isAfter(_start!)) {
      setState(
        () => _scheduleError = 'Waktu selesai harus setelah waktu mulai.',
      );
      return;
    }
    final lat = _latitude.text.trim();
    final lon = _longitude.text.trim();
    if (!_restricted && lat.isNotEmpty != lon.isNotEmpty) {
      setState(() => _error = 'Isi latitude dan longitude bersama-sama.');
      return;
    }
    setState(() => _saving = true);
    try {
      final fields = <String, String>{};
      if (_restricted) {
        fields['description'] = _description.text.trim();
        fields['organizer_notes'] = _notes.text.trim();
      } else {
        fields.addAll({
          'title': _title.text.trim(),
          'description': _description.text.trim(),
          'location_name': _location.text.trim(),
          'quota': _quota.text.trim(),
          'category': _category,
          'status': _draft ? 'draft' : 'published',
          'organizer_notes': _notes.text.trim(),
        });
        if (_removeCover && _event != null) fields['cover_image'] = '';
        if (_start != null) {
          fields['event_date'] = _start!.toUtc().toIso8601String();
        }
        if (_end != null) {
          fields['event_end'] = _end!.toUtc().toIso8601String();
        }
        if (lat.isNotEmpty) {
          fields['latitude'] = lat;
        }
        if (lon.isNotEmpty) {
          fields['longitude'] = lon;
        }
      }

      final files = <http.MultipartFile>[];
      if (_cover != null) {
        files.add(
          http.MultipartFile.fromBytes(
            'cover_image',
            _cover!.bytes,
            filename: _cover!.fileName,
          ),
        );
      }
      final path = _event == null
          ? '/api/events/'
          : '/api/events/${_event!.id}/';
      await api.multipart(
        path,
        method: _event == null ? 'POST' : 'PATCH',
        fields: fields,
        files: files,
      );
      if (!mounted) return;
      setState(() => _submitted = true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Event belum dapat disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _submitted
              ? 'Aksi berhasil'
              : _event == null
              ? 'Buat event'
              : 'Edit event',
        ),
      ),
      body: _submitted
          ? SafeArea(
              child: PungutSuccessPanel(
                title: _draft
                    ? 'Draf event tersimpan'
                    : _event?.status == 'draft'
                    ? 'Event berhasil dipublikasikan'
                    : 'Event berhasil disimpan',
                subtitle: _draft
                    ? '“${_title.text.trim()}” tersimpan sebagai draf dan hanya dapat dilihat oleh pemiliknya.'
                    : _event?.status == 'draft'
                    ? '“${_title.text.trim()}” sekarang dipublikasikan dan dapat ditemukan di daftar event.'
                    : '“${_title.text.trim()}” sudah tersimpan. Kamu bisa kembali ke daftar untuk melihat perubahannya.',
                buttonLabel: _event == null
                    ? 'Kembali ke daftar event'
                    : 'Kembali ke detail event',
                onPressed: () => Navigator.of(context).pop(true),
                scene: PungutScene.success,
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                children: [
                  PungutHeroCard(
                    title: _event == null
                        ? 'Rencanakan aksi bersih'
                        : 'Perbarui kegiatan',
                    subtitle: 'Bagikan rencana yang jelas agar lebih banyak relawan bisa ikut bergerak.',
                    eyebrow: 'KEGIATAN KOMUNITAS',
                    icon: Icons.calendar_month_outlined,
                    compact: true,
                    scene: PungutScene.park,
                  ),
                  const SizedBox(height: 14),
                  if (_restricted)
                    const _FormNote(
                      text: 'Event sedang berlangsung. Website hanya mengizinkan perubahan deskripsi dan catatan penyelenggara.',
                    ),
                  if (_error != null) ...[
                    _FormNote(text: _error!, error: true),
                    const SizedBox(height: 12),
                  ],
                  PungutFormSection(
                    title: _restricted ? 'Tentang kegiatan' : 'Informasi dasar',
                    subtitle: _restricted
                        ? 'Sampaikan pembaruan singkat untuk peserta.'
                        : 'Beri gambaran yang mudah dipahami calon relawan.',
                    icon: Icons.edit_note_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!_restricted) ...[
                          const PungutFieldLabel('Judul event', required: true),
                          TextFormField(
                            controller: _title,
                            maxLength: 200,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Bersih-bersih taman kota',
                              prefixIcon: Icon(Icons.title_rounded),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Judul wajib diisi.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                        ],
                        PungutFieldLabel(
                          'Deskripsi',
                          required: !_restricted && !_draft,
                        ),
                        TextFormField(
                          controller: _description,
                          minLines: 3,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            hintText: 'Ceritakan kegiatan dan hal yang perlu disiapkan.',
                            alignLabelWithHint: true,
                          ),
                          validator: (value) =>
                              !_restricted &&
                                  !_draft &&
                                  (value == null || value.trim().isEmpty)
                              ? 'Deskripsi wajib diisi untuk event publik.'
                              : null,
                        ),
                        if (!_restricted) ...[
                          const SizedBox(height: 14),
                          const PungutFieldLabel('Kategori'),
                          DropdownButtonFormField<String>(
                            initialValue: _category,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'beach',
                                child: Text('Pantai'),
                              ),
                              DropdownMenuItem(
                                value: 'river',
                                child: Text('Sungai'),
                              ),
                              DropdownMenuItem(
                                value: 'park',
                                child: Text('Taman kota'),
                              ),
                              DropdownMenuItem(
                                value: 'forest',
                                child: Text('Hutan'),
                              ),
                              DropdownMenuItem(
                                value: 'other',
                                child: Text('Lainnya'),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _category = value ?? 'other'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!_restricted) ...[
                    PungutFormSection(
                      title: 'Lokasi kegiatan',
                      subtitle: 'Bantu relawan menemukan titik kumpul.',
                      icon: Icons.place_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PungutFieldLabel(
                            'Nama tempat atau alamat',
                            required: !_draft,
                          ),
                          TextFormField(
                            controller: _location,
                            maxLength: 200,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Pantai Ancol, Jakarta Utara',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            validator: (value) =>
                                !_draft &&
                                    (value == null || value.trim().isEmpty)
                                ? 'Lokasi wajib diisi untuk event publik.'
                                : null,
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
                                color: PungutColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: EdgeInsets.zero,
                            title: const Text('Koordinat manual (lanjutan)'),
                            subtitle: const Text(
                              'Isi jika koordinat sudah diketahui',
                            ),
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _coordinateField(
                                      _latitude,
                                      'Latitude',
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: _coordinateField(
                                      _longitude,
                                      'Longitude',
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
                      title: 'Jadwal kegiatan',
                      subtitle: _draft
                          ? 'Opsional untuk draf. Jadwal wajib dilengkapi sebelum dipublikasikan.'
                          : 'Jadwal wajib diisi sebelum event dipublikasikan.',
                      icon: Icons.schedule_outlined,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _DateTimeButton(
                                  label: 'Mulai',
                                  value: _start,
                                  onDate: () => _pickDate(end: false),
                                  onTime: () => _pickTime(end: false),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _DateTimeButton(
                                  label: 'Selesai',
                                  value: _end,
                                  onDate: () => _pickDate(end: true),
                                  onTime: () => _pickTime(end: true),
                                ),
                              ),
                            ],
                          ),
                          if (_scheduleError != null) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _scheduleError!,
                                style: const TextStyle(
                                  color: PungutColors.orange,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PungutFormSection(
                      title: 'Kapasitas relawan',
                      subtitle:
                          'Atur jumlah peserta agar persiapan lebih mudah.',
                      icon: Icons.groups_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const PungutFieldLabel(
                            'Kuota peserta',
                            required: true,
                          ),
                          TextFormField(
                            controller: _quota,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: 25',
                              prefixIcon: Icon(Icons.people_outline),
                            ),
                            validator: (value) {
                              final quota = int.tryParse(value ?? '');
                              if (quota == null || quota < 1) {
                                return 'Kuota minimal 1 peserta.';
                              }
                              if (_event != null &&
                                  quota < _event!.participantCount) {
                                return 'Kuota tidak boleh kurang dari peserta yang terdaftar.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    PungutFormSection(
                      title: 'Foto sampul',
                      subtitle:
                          'Pilih foto yang memberi gambaran lokasi kegiatan.',
                      icon: Icons.image_outlined,
                      child: _CoverPicker(
                        existingPath: _removeCover ? null : _event?.coverImage,
                        pickedImage: _cover,
                        preparing: _preparingCover,
                        onPick: _pickCover,
                        onRemove: () => setState(() {
                          _cover = null;
                          _removeCover = true;
                        }),
                      ),
                    ),
                  ],
                  PungutFormSection(
                    title: 'Catatan penyelenggara',
                    subtitle: 'Tambahkan titik kumpul atau perlengkapan yang perlu dibawa.',
                    icon: Icons.sticky_note_2_outlined,
                    child: TextFormField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: bawa sarung tangan dan botol minum.',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                  if (!_restricted &&
                      (_event == null || _event!.status == 'draft')) ...[
                    Card(
                      child: SwitchListTile.adaptive(
                        key: const ValueKey('event-draft-switch'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                        ),
                        value: _draft,
                        onChanged: (value) => setState(() => _draft = value),
                        secondary: const Icon(Icons.edit_document),
                        title: const Text('Simpan sebagai draf'),
                        subtitle: Text(
                          _draft
                              ? 'Hanya pemilik yang dapat melihat. Matikan pilihan ini untuk mempublikasikan setelah melengkapi jadwal, lokasi, dan deskripsi.'
                              : 'Simpan privat tanpa melengkapi jadwal, lokasi, atau deskripsi sekarang.',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const ValueKey('event-save-button'),
                    onPressed: _saving || _preparingCover ? null : _submit,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _saving
                          ? 'Menyimpan…'
                          : _event == null
                          ? 'Buat event'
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

  Widget _coordinateField(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          if (value == null || value.trim().isEmpty) return null;
          final number = double.tryParse(value.trim());
          if (number == null) return 'Angka tidak valid.';
          final isLatitude = label == 'Latitude';
          if (isLatitude && (number < -90 || number > 90)) {
            return 'Gunakan rentang -90 sampai 90.';
          }
          if (!isLatitude && (number < -180 || number > 180)) {
            return 'Gunakan rentang -180 sampai 180.';
          }
          return null;
        },
      );

  DateTime _withTime(DateTime date, DateTime? prior) => DateTime(
    date.year,
    date.month,
    date.day,
    prior?.hour ?? 9,
    prior?.minute ?? 0,
  );

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateTimeButton extends StatelessWidget {
  const _DateTimeButton({
    required this.label,
    required this.value,
    required this.onDate,
    required this.onTime,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onDate;
  final VoidCallback onTime;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: PungutColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 7),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: PungutColors.background,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: PungutColors.line),
        ),
        child: Column(
          children: [
            _PickerRow(
              icon: Icons.calendar_month_outlined,
              value: value == null ? 'Pilih tanggal' : _formatDate(value!),
              onTap: onDate,
            ),
            const Divider(height: 1),
            _PickerRow(
              icon: Icons.schedule_outlined,
              value: value == null ? 'Pilih jam' : _formatTime(value!),
              onTap: onTime,
            ),
          ],
        ),
      ),
    ],
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(10),
    onTap: onTap,
    child: SizedBox(
      height: 38,
      child: Row(
        children: [
          Icon(icon, size: 17, color: PungutColors.moss),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PungutColors.deepGreen,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Icon(Icons.chevron_right, size: 17, color: PungutColors.muted),
        ],
      ),
    ),
  );
}

class _CoverPicker extends StatelessWidget {
  const _CoverPicker({
    required this.existingPath,
    required this.pickedImage,
    required this.preparing,
    required this.onPick,
    required this.onRemove,
  });

  final String? existingPath;
  final PreparedUploadImage? pickedImage;
  final bool preparing;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (preparing)
        const SizedBox(
          height: 170,
          child: Center(child: CircularProgressIndicator()),
        )
      else if (pickedImage != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            pickedImage!.bytes,
            height: 170,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        )
      else if (existingPath != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            AppConfig.absoluteUrl(existingPath!),
            height: 170,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const _NoCover(),
          ),
        )
      else
        const _NoCover(),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: preparing ? null : onPick,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Pilih foto sampul'),
          ),
          if (pickedImage != null || existingPath != null)
            TextButton(
              onPressed: preparing ? null : onRemove,
              child: const Text('Hapus foto'),
            ),
        ],
      ),
      const Text(
        'JPG, PNG, atau WebP · foto otomatis diperkecil sebelum dikirim',
        style: TextStyle(color: PungutColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _NoCover extends StatelessWidget {
  const _NoCover();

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
          Icon(
            Icons.add_photo_alternate_outlined,
            color: PungutColors.green,
            size: 34,
          ),
          SizedBox(height: 8),
          Text(
            'Tambahkan foto kegiatan',
            style: TextStyle(
              color: PungutColors.deepGreen,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'JPG, PNG, atau WebP · diperkecil otomatis',
            style: TextStyle(color: PungutColors.muted, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class _FormNote extends StatelessWidget {
  const _FormNote({required this.text, this.error = false});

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

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
String _formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
