import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/session.dart';
import '../../core/theme.dart';
import 'login_page.dart';
import 'register_page.dart';

/// Modul 1 - Authentication & User Profile (PIC: Faaiz Abdallah Dhewanto).
/// API: /api/accounts/ (login/logout bersama ada di /api/auth/)
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final text = Theme.of(context).textTheme;
    final user = session.user;

    if (user == null) {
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

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: PungutColors.softGreen,
              child: Text(
                user.displayName.characters.first.toUpperCase(),
                style: const TextStyle(fontSize: 26, color: PungutColors.green),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.displayName, style: text.titleLarge),
                  Text(
                    '@${user.username}',
                    style: const TextStyle(color: PungutColors.muted),
                  ),
                  if (user.isAdmin)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Chip(
                        label: Text('Admin'),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => context.read<Session>().logout(),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}
