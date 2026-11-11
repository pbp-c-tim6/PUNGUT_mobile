import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Tampilan sementara untuk halaman modul yang belum diisi.
/// Hapus pemakaiannya begitu halaman modul sudah dibuat.
class ModulePlaceholder extends StatelessWidget {
  const ModulePlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.pic,
  });

  final IconData icon;
  final String title;
  final String description;
  final String pic;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: PungutColors.softGreen,
              child: Icon(icon, size: 36, color: PungutColors.green),
            ),
            const SizedBox(height: 16),
            Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              description,
              style: text.bodyMedium?.copyWith(color: PungutColors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text('PIC: $pic', style: text.labelMedium?.copyWith(color: PungutColors.muted)),
          ],
        ),
      ),
    );
  }
}
