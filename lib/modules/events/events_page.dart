import 'package:flutter/material.dart';

import '../../widgets/module_placeholder.dart';

/// Modul 2 - Event Management & Location Report (PIC: Michelle Yuyun Margarethy Aritonang).
/// API: /api/events/
class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModulePlaceholder(
      icon: Icons.event_outlined,
      title: 'Event & Laporan',
      description: 'Daftar event clean-up dan laporan lokasi kotor.',
      pic: 'Michelle Yuyun Margarethy Aritonang',
    );
  }
}
