import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/session.dart';
import '../../../core/theme.dart';
import 'edit_profile_page.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'settings_page.dart';

/// Modul 1 - Authentication & User Profile (PIC: Faaiz Abdallah Dhewanto).
/// API: /api/accounts/ (login/logout bersama ada di /api/auth/)
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _sections = ['Aktivitas', 'Event', 'Lencana', 'Tentang'];
  int _selectedSection = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Session>().user;
    if (user == null) return _buildSignedOut(context);

    final initial = user.displayName.trim().isEmpty
        ? 'P'
        : user.displayName.trim().characters.first.toUpperCase();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        SizedBox(
          height: 218,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                height: 164,
                width: double.infinity,
                child: Image.asset(
                  'Background.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: PungutColors.deepGreen,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.eco_outlined,
                      color: Colors.white70,
                      size: 48,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 18,
                top: 16,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Pengaturan',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            SettingsPage(onNavigate: widget.onNavigate),
                      ),
                    ),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                top: 130,
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 38,
                    backgroundColor: const Color(0xFF91CEBB),
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: PungutColors.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 18,
                top: 171,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PungutColors.deepGreen,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: PungutColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditProfilePage(
                        user: user,
                        onNavigate: widget.onNavigate,
                      ),
                    ),
                  ),
                  child: const Text('Edit profil'),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.displayName,
                style: const TextStyle(
                  color: PungutColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '@${user.username} · Komunitas PUNGUT',
                style: const TextStyle(color: PungutColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 4),
              const Text(
                'Aksi bersih-bersihmu akan tampil di profil komunitas.',
                style: TextStyle(color: PungutColors.ink, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE9E9E6)),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Row(
                  children: [
                    _ProfileStat(value: '—', label: 'Aksi'),
                    _ProfileStat(value: '— kg', label: 'Terkumpul'),
                    _ProfileStat(value: '—', label: 'Pengikut'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_sections.length, (index) {
                    final selected = index == _selectedSection;
                    return Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: InkWell(
                        onTap: () => setState(() => _selectedSection = index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            children: [
                              Text(
                                _sections[index],
                                style: TextStyle(
                                  color: selected
                                      ? PungutColors.ink
                                      : PungutColors.muted,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                height: 2,
                                width: selected ? 48 : 0,
                                color: PungutColors.deepGreen,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const Divider(height: 1, color: PungutColors.line),
              const SizedBox(height: 14),
              _buildSelectedSection(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSignedOut(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_outline,
              size: 64,
              color: PungutColors.muted,
            ),
            const SizedBox(height: 12),
            Text('Kamu belum masuk', style: text.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Masuk untuk melihat profil dan kontribusimu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LoginPage())),
              child: const Text('Masuk'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const RegisterPage())),
              child: const Text('Daftar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedSection() {
    switch (_selectedSection) {
      case 0:
        return const _EmptySection(
          title: 'Aktivitas terbaru',
          message: 'Aktivitas bersih-bersihmu akan muncul di sini.',
          icon: Icons.cleaning_services_outlined,
        );
      case 1:
        return const _EmptySection(
          title: 'Event terbaru',
          message: 'Event yang kamu ikuti akan tampil di sini.',
          icon: Icons.event_outlined,
        );
      case 2:
        return const _EmptySection(
          title: 'Lencana',
          message: 'Lencana pencapaianmu akan tampil di sini.',
          icon: Icons.emoji_events_outlined,
        );
      default:
        return const _EmptySection(
          title: 'Tentang',
          message: 'Tambahkan bio melalui halaman edit profil.',
          icon: Icons.info_outline,
        );
    }
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: PungutColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: PungutColors.muted, fontSize: 11),
        ),
      ],
    ),
  );
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: PungutColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE9E9E6)),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: PungutColors.muted),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: PungutColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}
