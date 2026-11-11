import 'package:flutter/material.dart';

import '../../widgets/module_placeholder.dart';

/// Modul 5 - Notifikasi (dibuka dari ikon lonceng di app bar).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: const ModulePlaceholder(
        icon: Icons.notifications_outlined,
        title: 'Notifikasi',
        description: 'Notifikasi event baru, ajakan, komentar, dan pengingat.',
        pic: 'Muhammad Sabri',
      ),
    );
  }
}
