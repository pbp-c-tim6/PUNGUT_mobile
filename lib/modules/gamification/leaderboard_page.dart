import 'package:flutter/material.dart';

import '../../widgets/module_placeholder.dart';

/// Modul 5 - Gamifikasi, Analytics & System Administration (PIC: Muhammad Sabri).
/// API: /api/gamification/
class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ModulePlaceholder(
      icon: Icons.emoji_events_outlined,
      title: 'Peringkat',
      description: 'Leaderboard, badges, dan streak mingguan.',
      pic: 'Muhammad Sabri',
    );
  }
}
