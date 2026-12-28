import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../services/accounts_service.dart';
import 'account_navigation_bar.dart';
import 'edit_profile_page.dart';
import 'profile_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _profilePrivate = false;
  Map<String, bool> _notificationPreferences = {
    for (final option in _notificationOptions) option.field: true,
  };
  String? _profilePictureUrl;

  static const _notificationOptions =
      <({String field, String title, String description})>[
        (
          field: 'notify_new_followers',
          title: 'Pengikut baru',
          description: 'Saat seseorang menjadi follower yang diterima.',
        ),
        (
          field: 'notify_comments',
          title: 'Komentar dan balasan',
          description: 'Komentar atau balasan di aktivitas dan event.',
        ),
        (
          field: 'notify_event_activity',
          title: 'Aktivitas event',
          description: 'Peserta baru, event terbit, dan pengajuan aktivitas yang menunggu tinjauan.',
        ),
        (
          field: 'notify_activity_reviews',
          title: 'Tinjauan aktivitas',
          description: 'Hasil verifikasi aktivitas event.',
        ),
        (
          field: 'notify_report_reviews',
          title: 'Tinjauan laporan',
          description: 'Hasil verifikasi laporan.',
        ),
        (
          field: 'notify_event_reminders',
          title: 'Pengingat event',
          description: 'Pengingat untuk event yang akan datang.',
        ),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSettings());
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfilePicture());
  }

  Future<void> _loadSettings() async {
    final session = context.read<Session>();
    if (!session.isLoggedIn) return;
    try {
      final settings = await AccountsService(session.api).getSettings();
      if (!mounted) return;
      setState(() {
        _profilePrivate = settings['is_private'] as bool? ?? false;
        _notificationPreferences = {
          for (final option in _notificationOptions)
            option.field: settings[option.field] as bool? ?? true,
        };
      });
    } on ApiException {
      // Keep the UI usable if account settings cannot be loaded.
    }
  }

  Future<void> _loadProfilePicture() async {
    final session = context.read<Session>();
    final userId = session.user?.id;
    if (userId == null) return;
    try {
      final profile = await AccountsService(session.api).getProfile(userId);
      if (!mounted) return;
      setState(() {
        _profilePictureUrl = profile['profile_picture_url'] as String?;
      });
    } on ApiException {
      // Keep the initials avatar if profile data cannot be loaded.
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Session>().user;
    final name = user?.displayName ?? 'Profil PUNGUT';
    final username = user == null
        ? 'Masuk untuk mengelola akun'
        : '@${user.username} · Komunitas PUNGUT';
    final initial = name.trim().isEmpty
        ? 'P'
        : name.trim().characters.first.toUpperCase();

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Kembali',
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFE9E9E6)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(Icons.chevron_left, color: PungutColors.ink),
          ),
        ),
        title: const Text('Pengaturan'),
      ),
      bottomNavigationBar: AccountNavigationBar(
        onDestinationSelected: _navigateToTab,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        children: [
          const Text(
            'Kelola akunmu',
            style: TextStyle(
              color: PungutColors.ink,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Atur profil, keamanan, dan notifikasi kamu.',
            style: TextStyle(color: PungutColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE9E9E6)),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: user == null
                      ? null
                      : () => openUserProfile(context, user.id),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFFE6EFE4),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: const Color(0xFF91CEBB),
                      child:
                          _profilePictureUrl == null ||
                              _profilePictureUrl!.isEmpty
                          ? _AccountInitial(initial: initial)
                          : ClipOval(
                              child: Image.network(
                                _profilePictureUrl!,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _AccountInitial(initial: initial),
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: PungutColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        username,
                        style: const TextStyle(
                          color: PungutColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'AKUN & PREFERENSI',
            style: TextStyle(
              color: PungutColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE9E9E6)),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                _SettingsRow(
                  icon: Icons.person_outline,
                  title: 'Profil Publik',
                  subtitle: 'Nama, foto, dan bio kamu',
                  onTap: user == null
                      ? null
                      : () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EditProfilePage(
                                user: user,
                                onNavigate: widget.onNavigate,
                              ),
                            ),
                          );
                          if (mounted) _loadProfilePicture();
                        },
                ),
                const _SettingsDivider(),
                _SettingsRow(
                  icon: Icons.settings,
                  title: 'Akun',
                  subtitle: 'Informasi akun dan kata sandi',
                  onTap: () => _showAccountDetails(context, user),
                ),
                const _SettingsDivider(),
                _SettingsRow(
                  icon: Icons.lock_outline,
                  title: 'Privasi',
                  subtitle: 'Kelola siapa yang dapat melihat profilmu',
                  onTap: () => _showPreferenceDialog(
                    context,
                    title: 'Privasi',
                    label: 'Profil privat (hanya follower yang bisa melihat)',
                    value: _profilePrivate,
                    onChanged: (value) async {
                      final session = context.read<Session>();
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await AccountsService(session.api)
                            .updateSettings(fields: {'is_private': value});
                        if (!mounted) return false;
                        setState(() => _profilePrivate = value);
                        return true;
                      } on ApiException catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                        return false;
                      }
                    },
                  ),
                ),
                const _SettingsDivider(),
                _SettingsRow(
                  icon: Icons.notifications_none,
                  title: 'Notifikasi',
                  subtitle: 'Atur jenis notifikasi yang kamu terima',
                  onTap: _showNotificationPreferencesDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE6EFE4),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kamu yang pegang kendali',
                  style: TextStyle(
                    color: PungutColors.deepGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Sesuaikan privasi dan notifikasi agar tetap nyaman terhubung dengan komunitas.',
                  style: TextStyle(
                    color: PungutColors.deepGreen,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar dari akun'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: PungutColors.deepGreen,
                side: const BorderSide(color: PungutColors.line),
              ),
            ),
          ],
        ],
      ),
    );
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

  Future<void> _showAccountDetails(
    BuildContext context,
    CurrentUser? user,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Akun'),
        content: Text(
          user == null
              ? 'Masuk untuk melihat informasi akun.'
              : 'Username: @${user.username}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
          if (user != null)
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                _showChangePasswordDialog();
              },
              child: const Text('Ubah kata sandi'),
            ),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final oldPassword = TextEditingController();
    final newPassword = TextEditingController();
    final confirmation = TextEditingController();
    var loading = false;
    String? error;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Ubah kata sandi'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: oldPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata sandi lama',
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Kata sandi lama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: newPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata sandi baru',
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Kata sandi baru wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirmation,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Ulangi kata sandi baru',
                      ),
                      validator: (value) => value != newPassword.text
                          ? 'Konfirmasi kata sandi tidak cocok'
                          : null,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: loading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        loading = true;
                        error = null;
                      });
                      try {
                        final session = dialogContext.read<Session>();
                        await AccountsService(session.api).changePassword(
                          oldPassword: oldPassword.text,
                          newPassword: newPassword.text,
                        );
                        if (!dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kata sandi berhasil diubah.'),
                          ),
                        );
                      } on ApiException catch (e) {
                        setDialogState(() {
                          loading = false;
                          error = e.message;
                        });
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    oldPassword.dispose();
    newPassword.dispose();
    confirmation.dispose();
  }

  Future<void> _showPreferenceDialog(
    BuildContext context, {
    required String title,
    required String label,
    required bool value,
    required Future<bool> Function(bool) onChanged,
  }) async {
    var changing = false;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            value: value,
            onChanged: changing
                ? null
                : (newValue) async {
                    setDialogState(() => changing = true);
                    final updated = await onChanged(newValue);
                    if (!context.mounted) return;
                    setDialogState(() {
                      if (updated) value = newValue;
                      changing = false;
                    });
                  },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showNotificationPreferencesDialog() async {
    var changing = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Notifikasi'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final option in _notificationOptions)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(option.title),
                      subtitle: Text(option.description),
                      value: _notificationPreferences[option.field] ?? true,
                      onChanged: changing
                          ? null
                          : (value) async {
                              setDialogState(() => changing = true);
                              await _updateNotificationPreference(
                                option.field,
                                value,
                              );
                              if (!dialogContext.mounted) return;
                              setDialogState(() => changing = false);
                            },
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateNotificationPreference(String field, bool value) async {
    final session = context.read<Session>();
    try {
      await AccountsService(session.api).updateSettings(fields: {field: value});
      if (!mounted) return;
      setState(() => _notificationPreferences[field] = value);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk kembali untuk melihat profil.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;
    await context.read<Session>().logout();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}

class _AccountInitial extends StatelessWidget {
  const _AccountInitial({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) => Text(
    initial,
    style: const TextStyle(
      color: PungutColors.ink,
      fontSize: 21,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE6EFE4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: PungutColors.green, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: PungutColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: PungutColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: PungutColors.ink),
        ],
      ),
    ),
  );
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    thickness: 1,
    indent: 68,
    color: Color(0xFFE9E9E6),
  );
}
