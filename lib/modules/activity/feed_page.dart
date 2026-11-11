import 'package:flutter/material.dart';

import '../../widgets/module_placeholder.dart';

/// Modul 4 - Activity Tracking & Community Feed (PIC: Kevin Ryan Ezekiel).
/// API: /api/activity/
class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModulePlaceholder(
      icon: Icons.dynamic_feed_outlined,
      title: 'Feed Aktivitas',
      description: 'Lini masa aktivitas clean-up, like, komentar, dan pencatatan aktivitas.',
      pic: 'Kevin Ryan Ezekiel',
    );
  }
}
