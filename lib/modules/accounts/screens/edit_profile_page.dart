import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../services/accounts_service.dart';
import 'account_navigation_bar.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.user, this.onNavigate});

  final CurrentUser user;
  final ValueChanged<int>? onNavigate;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _displayName;
  final _bio = TextEditingController();
  final _area = TextEditingController();
  final _website = TextEditingController();
  final _imagePicker = ImagePicker();
  int _bioLength = 0;
  String? _profilePictureUrl;
  Uint8List? _selectedPictureBytes;
  String? _selectedPictureFilename;
  bool _selectingPicture = false;

  @override
  void initState() {
    super.initState();
    final nameParts = widget.user.displayName.trim().split(RegExp(r'\s+'));
    _firstName = TextEditingController(
      text: nameParts.isEmpty ? '' : nameParts.first,
    );
    _lastName = TextEditingController(
      text: nameParts.length > 1 ? nameParts.skip(1).join(' ') : '',
    );
    _displayName = TextEditingController(text: widget.user.displayName);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  Future<void> _loadProfile() async {
    try {
      final session = context.read<Session>();
      final profile = await AccountsService(session.api)
          .getProfile(widget.user.id);
      if (!mounted) return;
      setState(() {
        _firstName.text = profile['first_name'] as String? ?? _firstName.text;
        _lastName.text = profile['last_name'] as String? ?? _lastName.text;
        _displayName.text =
            profile['display_name'] as String? ?? _displayName.text;
        _bio.text = profile['bio'] as String? ?? _bio.text;
        _bioLength = _bio.text.length;
        _area.text = profile['neighborhood'] as String? ?? _area.text;
        _website.text = profile['website'] as String? ?? _website.text;
        _profilePictureUrl = profile['profile_picture_url'] as String?;
      });
    } on ApiException {
      // Keep the locally available session fields if profile loading fails.
    }
  }

  Future<void> _selectProfilePicture() async {
    setState(() => _selectingPicture = true);
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran foto maksimal 5 MB.')),
        );
        return;
      }
      if (!mounted) return;
      setState(() {
        _selectedPictureBytes = bytes;
        _selectedPictureFilename = file.name;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat memilih foto: $error')),
      );
    } finally {
      if (mounted) setState(() => _selectingPicture = false);
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _displayName.dispose();
    _bio.dispose();
    _area.dispose();
    _website.dispose();
    super.dispose();
  }

  bool _saving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final session = context.read<Session>();
      final service = AccountsService(session.api);
      final updatedProfile = await service.updateProfile(
        widget.user.id,
        fields: {
          'first_name': _firstName.text.trim(),
          'last_name': _lastName.text.trim(),
          'display_name': _displayName.text.trim(),
          'bio': _bio.text.trim(),
          'neighborhood': _area.text.trim(),
          'website': _website.text.trim(),
        },
        profilePictureBytes: _selectedPictureBytes,
        profilePictureFilename: _selectedPictureFilename,
      );
      if (_selectedPictureBytes != null) {
        final updatedPictureUrl =
            updatedProfile['profile_picture_url'] as String?;
        if (updatedPictureUrl == null || updatedPictureUrl.isEmpty) {
          throw const FormatException(
            'Server did not confirm the profile picture upload.',
          );
        }
        if (updatedPictureUrl == _profilePictureUrl) {
          throw const FormatException(
            'Server did not report a changed profile picture. '
            'Check that profile picture uploads are enabled on the server.',
          );
        }
        _profilePictureUrl = updatedPictureUrl;
      }
      await session.updateCurrentUser(
        displayName: _displayName.text.trim(),
        profilePictureUrl: _profilePictureUrl,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _navigateToTab(int index) {
    final onNavigate = widget.onNavigate;
    if (onNavigate == null) {
      Navigator.of(context).maybePop();
      return;
    }
    onNavigate(index);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.user.displayName.trim().isEmpty
        ? 'P'
        : widget.user.displayName.trim().characters.first.toUpperCase();

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
          child: _BackButton(onPressed: () => Navigator.of(context).pop()),
        ),
        title: const Text('Edit Profil'),
      ),
      bottomNavigationBar: AccountNavigationBar(
        onDestinationSelected: _navigateToTab,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            const Text(
              'Profil Publik',
              style: TextStyle(
                color: PungutColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Perbarui cara tetangga melihat kamu di komunitas.',
              style: TextStyle(color: PungutColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE6EFE4),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: Colors.white,
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: const Color(0xFF91CEBB),
                      child: _selectedPictureBytes != null
                          ? ClipOval(
                              child: Image.memory(
                                _selectedPictureBytes!,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              ),
                            )
                          : _profilePictureUrl != null &&
                                _profilePictureUrl!.isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                _profilePictureUrl!,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Text(
                                  initial,
                                  style: const TextStyle(
                                    color: PungutColors.ink,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              initial,
                              style: const TextStyle(
                                color: PungutColors.ink,
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Foto Profil',
                        style: TextStyle(
                          color: PungutColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      OutlinedButton(
                        onPressed: _selectingPicture || _saving
                            ? null
                            : _selectProfilePicture,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: PungutColors.deepGreen,
                          side: const BorderSide(color: PungutColors.line),
                        ),
                        child: Text(
                          _selectingPicture
                              ? 'Memilih...'
                              : _selectedPictureBytes == null
                              ? 'Ganti Foto'
                              : 'Pilih Foto Lain',
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'JPG atau PNG · maks 5 MB',
                        style: TextStyle(
                          color: PungutColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ProfileField(
                    label: 'Nama Depan',
                    controller: _firstName,
                    hint: 'Nama depan',
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama depan wajib diisi'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ProfileField(
                    label: 'Nama Belakang',
                    controller: _lastName,
                    hint: 'Nama belakang',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ProfileField(
              label: 'Nama Tampilan',
              controller: _displayName,
              hint: 'Nama lengkap',
              helper: 'Nama yang terlihat oleh anggota komunitas lain.',
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama tampilan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bio',
                  style: TextStyle(
                    color: PungutColors.deepGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$_bioLength / 160',
                  style: const TextStyle(
                    color: PungutColors.muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _bio,
              maxLines: 4,
              maxLength: 160,
              onChanged: (value) => setState(() => _bioLength = value.length),
              decoration: _fieldDecoration(
                'Ceritakan apa yang memotivasimu dalam kegiatan bersih-bersih...',
              ).copyWith(counterText: ''),
            ),
            const SizedBox(height: 14),
            _ProfileField(
              label: 'Kawasan / Kelurahan',
              controller: _area,
              hint: 'Contoh: Menteng, Jakarta Pusat',
            ),
            const SizedBox(height: 14),
            _ProfileField(
              label: 'Website / Sosial Media',
              controller: _website,
              hint: 'https://',
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: PungutColors.deepGreen,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: PungutColors.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: const Color(0xFF304A31),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan Perubahan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.controller,
    required this.hint,
    this.helper,
    this.validator,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final String? helper;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: PungutColors.deepGreen,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 6),
      TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        decoration: _fieldDecoration(hint),
      ),
      if (helper != null) ...[
        const SizedBox(height: 6),
        Text(
          helper!,
          style: const TextStyle(color: PungutColors.muted, fontSize: 11),
        ),
      ],
    ],
  );
}

InputDecoration _fieldDecoration(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: PungutColors.muted, fontSize: 13),
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: Color(0xFFC9D8C8)),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(color: PungutColors.green),
  ),
  errorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: Colors.red.shade300),
  ),
  focusedErrorBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: Colors.red.shade700),
  ),
);

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: 'Kembali',
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFE9E9E6)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
    ),
    icon: const Icon(Icons.chevron_left, color: PungutColors.ink),
  );
}
