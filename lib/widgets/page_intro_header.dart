import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Header seragam untuk halaman utama tab (judul + subjudul).
class PageIntroHeader extends StatelessWidget {
  const PageIntroHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 6),
  });

  final String title;
  final String subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: PungutColors.muted, height: 1.35),
          ),
        ],
      ),
    );
  }
}
