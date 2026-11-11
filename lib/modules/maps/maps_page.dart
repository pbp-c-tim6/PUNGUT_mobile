import 'package:flutter/material.dart';

import '../../widgets/module_placeholder.dart';

/// Modul 3 - Maps & Interactive Location (PIC: Adinda Madya Aliyah).
/// API: /api/maps/
class MapsPage extends StatelessWidget {
  const MapsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModulePlaceholder(
      icon: Icons.map_outlined,
      title: 'Peta',
      description: 'Titik laporan lokasi kotor dan event aktif di peta, dengan filter.',
      pic: 'Adinda Madya Aliyah',
    );
  }
}
