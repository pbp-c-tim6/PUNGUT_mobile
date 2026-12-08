import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/session.dart';
import '../core/theme.dart';
import '../modules/accounts/screens/profile_page.dart';
import '../modules/activity/feed_page.dart';
import '../modules/events/events_page.dart';
import '../modules/gamification/leaderboard_page.dart';
import '../modules/gamification/notifications_page.dart';
import '../modules/maps/maps_page.dart';
import '../widgets/pungut_logo.dart';

class _Tab {
  const _Tab(this.label, this.title, this.icon, this.selectedIcon, this.page);

  final String label;
  final String title;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

/// Kerangka utama: app bar + navigasi bawah dengan satu tab per modul.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  List<_Tab> get _tabs => [
    _Tab(
      'Aktivitas',
      'PUNGUT',
      Icons.dynamic_feed_outlined,
      Icons.dynamic_feed,
      FeedPage(),
    ),
    _Tab('Event', 'Event', Icons.event_outlined, Icons.event, EventsPage()),
    _Tab('Peta', 'Peta', Icons.map_outlined, Icons.map, MapsPage()),
    _Tab(
      'Peringkat',
      'Peringkat',
      Icons.emoji_events_outlined,
      Icons.emoji_events,
      LeaderboardPage(),
    ),
    _Tab(
      'Profil',
      'Profil',
      Icons.person_outline,
      Icons.person,
      ProfilePage(onNavigate: (index) => setState(() => _index = index)),
    ),
  ];

  int _index = 0;

  String _initials(CurrentUser? user) {
    if (user == null) return 'FN';
    final name = user.displayName.trim();
    if (name.isEmpty) return user.username.substring(0, 1).toUpperCase();
    final parts = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final loggedIn = session.isLoggedIn;
    final tab = _tabs[_index];
    final isFeed = tab.title == 'PUNGUT';

    return Scaffold(
      appBar: _index == 4
          ? null
          : AppBar(
              title: isFeed
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PungutLogo(size: 28),
                        const SizedBox(width: 10),
                        Text(tab.title),
                      ],
                    )
                  : Text(tab.title),
              actions: [
                if (isFeed) ...[
                  IconButton(
                    tooltip: loggedIn ? 'Notifikasi' : null,
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: PungutColors.ink,
                    ),
                    onPressed: () {
                      if (loggedIn) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NotificationsPage(),
                          ),
                        );
                      } else {
                        setState(() => _index = 4);
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap: () => setState(() => _index = 4),
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: const Color(0xFFA7DEC9),
                        child: Text(
                          _initials(session.user),
                          style: const TextStyle(
                            color: PungutColors.ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ] else if (loggedIn)
                  IconButton(
                    tooltip: 'Notifikasi',
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationsPage(),
                      ),
                    ),
                  ),
              ],
            ),
      // IndexedStack menjaga posisi scroll & data tiap tab saat berpindah tab.
      body: IndexedStack(
        index: _index,
        children: [for (final t in _tabs) t.page],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in _tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}
