import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/page_intro_header.dart';
import '../accounts/screens/edit_profile_page.dart';
import '../accounts/screens/profile_page.dart';
import '../accounts/services/accounts_service.dart';
import 'admin_dashboard_page.dart';
import 'badges_page.dart';
import 'dashboard_page.dart';
import 'models.dart';

/// Modul 5 - Gamifikasi, Analytics & System Administration (PIC: Muhammad Sabri).
/// Data: GET /api/gamification/leaderboard/?period=month|all|neighborhood
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  static const _periods = {
    'month': 'Bulan ini',
    'all': 'Semua Periode',
    'neighborhood': 'Lingkungan Saya',
  };

  String _period = 'month';
  Leaderboard? _data;
  String? _userNeighborhood;
  String? _error;
  bool _loading = true;
  bool? _wasLoggedIn;
  int _latestRequest = 0;

  Future<void> _load() async {
    final request = ++_latestRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    final session = context.read<Session>();
    final user = session.user;
    if (user == null) {
      _userNeighborhood = null;
    } else if (_period == 'neighborhood') {
      try {
        final profile = await AccountsService(session.api).getProfile(user.id);
        if (mounted && request == _latestRequest) {
          _userNeighborhood = (profile['neighborhood'] as String?)?.trim();
        }
      } on ApiException {
        // Abaikan jika gagal memuat profil; leaderboard tetap dimuat.
      }
    }
    try {
      final json = await session.api.get(
        '/api/gamification/leaderboard/',
        query: {'period': _period},
      );
      if (!mounted || request != _latestRequest) return;
      setState(
        () => _data = Leaderboard.fromJson(json as Map<String, dynamic>),
      );
    } on ApiException catch (e) {
      if (!mounted || request != _latestRequest) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && request == _latestRequest) {
        setState(() => _loading = false);
      }
    }
  }

  void _selectPeriod(String period) {
    if (period == _period) return;
    setState(() => _period = period);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    // Muat ulang saat pertama tampil dan setiap kali status login berubah
    // (peringkat "Lingkungan" bergantung pada user yang login).
    final loggedIn = context.select<Session, bool>((s) => s.isLoggedIn);
    if (_wasLoggedIn != loggedIn) {
      _wasLoggedIn = loggedIn;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    return Column(
      children: [
        const PageIntroHeader(
          title: 'Peringkat',
          subtitle:
              'Apresiasi relawan dan komunitas paling aktif dalam aksi bersih lingkungan.',
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
          if (loggedIn) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const DashboardPage())),
              icon: const Icon(Icons.insights_outlined),
              label: const Text('Dashboard Saya'),
            ),
            const SizedBox(height: 12),
          ],
          if (context.select<Session, bool>((s) => s.isAdmin)) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
              ),
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Dashboard Admin'),
            ),
            const SizedBox(height: 12),
          ],
          const _HeaderCard(),
          const SizedBox(height: 8),
          // Sama seperti tab di web; Lencana hanya untuk user yang login (API-nya butuh login).
          if (loggedIn) ...[
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'leaderboard', label: Text('Leaderboard')),
                ButtonSegment(value: 'badges', label: Text('Lencana')),
              ],
              selected: const {'leaderboard'},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                if (s.first == 'badges') {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const BadgesPage()));
                }
              },
            ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final e in _periods.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _period == e.key,
                  showCheckmark: false,
                  shape: const StadiumBorder(
                    side: BorderSide(color: PungutColors.line),
                  ),
                  selectedColor: PungutColors.deepGreen,
                  backgroundColor: PungutColors.softGreen,
                  labelStyle: TextStyle(
                    color: _period == e.key ? Colors.white : PungutColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => _selectPeriod(e.key),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _showScoringInfo,
              child: const Text('Cara kerja penilaian?'),
            ),
          ),
          const SizedBox(height: 4),
          ..._content(context.select<Session, int?>((s) => s.user?.id)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showScoringInfo() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Cara kerja penilaian'),
      content: const Text(
        // Teksnya sama dengan penjelasan di situs web.
        'Poin dihitung dari bobot sampah (kg) pada laporan clean-up yang diverifikasi '
        'admin dan aktivitas event yang diverifikasi penyelenggara. Setiap 1 kg '
        'bernilai 1 poin, dibulatkan ke bawah.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );

  List<Widget> _content(int? myId) {
    if (_loading && _data?.period != _period) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 80),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null) {
      return [
        _Message(
          icon: Icons.cloud_off_outlined,
          text: _error!,
          action: FilledButton(
            onPressed: _load,
            child: const Text('Coba lagi'),
          ),
        ),
      ];
    }
    final data = _data!;
    if (data.needsNeighborhood) {
      final currentUser = context.read<Session>().user;
      return [
        _Message(
          icon: Icons.location_city_outlined,
          text: currentUser != null
              ? 'Isi kota atau kabupaten kamu di profil untuk melihat peringkat di lingkunganmu.'
              : 'Masuk untuk melihat peringkat di lingkunganmu.',
          action: currentUser == null
              ? null
              : FilledButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfilePage(user: currentUser),
                      ),
                    );
                    if (mounted) _load();
                  },
                  icon: const Icon(Icons.location_city_outlined, size: 18),
                  label: const Text('Atur Kota / Kabupaten'),
                ),
        ),
      ];
    }
    return [
      if (_period == 'neighborhood' &&
          _userNeighborhood != null &&
          _userNeighborhood!.isNotEmpty) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: PungutColors.softGreen,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: PungutColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: PungutColors.deepGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  'Lingkungan Saya · $_userNeighborhood',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PungutColors.deepGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
      _SummaryCard(data: data),
      const SizedBox(height: 16),
      if (data.entries.isEmpty)
        const _Message(
          icon: Icons.emoji_events_outlined,
          text: 'Belum ada kontribusi terverifikasi di periode ini.',
        )
      else ...[
        // shortcut: podium = 3 entri pertama di daftar (peringkat kembar tampil dengan nomor yang sama).
        _Podium(entries: data.entries.take(3).toList()),
        const SizedBox(height: 16),
        for (final entry in data.entries.skip(3))
          _LeaderRow(entry: entry, highlight: entry.userId == myId),
      ],
    ];
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Text(
        'Papan Peringkat Komunitas',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ),
  );
}

/// Podium 3 besar: juara 1 di tengah, 2 di kiri, 3 di kanan (seperti di Figma).
class _Podium extends StatelessWidget {
  const _Podium({required this.entries});

  final List<LeaderboardEntry> entries;

  // index entri -> (tinggi balok, warna balok, warna angka, radius avatar)
  static final _styles = [
    (112.0, PungutColors.deepGreen, Colors.white, 28.0),
    (80.0, _step2, PungutColors.deepGreen, 24.0),
    (60.0, PungutColors.softGreen, PungutColors.deepGreen, 24.0),
  ];

  // Turunan hijau tema (bukan warna baru): hijau 28% di atas putih.
  static final _step2 = Color.alphaBlend(
    PungutColors.green.withValues(alpha: 0.28),
    Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    Widget column(int index) {
      final entry = entries[index];
      final (height, color, numberColor, radius) = _styles[index];
      final avatar = entry.avatarUrl;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => openUserProfile(context, entry.userId),
                child: CircleAvatar(
                  radius: radius,
                  backgroundColor: index == 0
                      ? PungutColors.deepGreen
                      : PungutColors.softGreen,
                  foregroundImage: avatar != null ? NetworkImage(avatar) : null,
                  child: Text(
                    entry.initials,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: index == 0 ? Colors.white : PungutColors.green,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                entry.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              Text(
                '${entry.points} pts · ${entry.impactKg.toStringAsFixed(2)} kg',
                style: const TextStyle(color: PungutColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Container(
                height: height,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                ),
                child: Text(
                  '${entry.rank}',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: numberColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final index in const [1, 0, 2])
              if (index < entries.length)
                column(index)
              else
                const Expanded(child: SizedBox()),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final Leaderboard data;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          Text(
            label,
            style: const TextStyle(color: PungutColors.muted, fontSize: 12),
          ),
        ],
      ),
    );

    return Card(
      color: PungutColors.softGreen,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            stat('${data.participantCount}', 'Relawan aktif'),
            stat(
              '${data.totalWasteKg.toStringAsFixed(1)} kg',
              'Sampah terkelola',
            ),
            stat('${data.totalPoints}', 'Total poin'),
          ],
        ),
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.entry, this.highlight = false});

  final LeaderboardEntry entry;
  final bool highlight; // baris milik user yang sedang login

  static const _medals = {
    1: Color(0xFFD4A017),
    2: Color(0xFF9EA7AD),
    3: Color(0xFFB0703C),
  };

  @override
  Widget build(BuildContext context) {
    final medal = _medals[entry.rank];
    final avatar = entry.avatarUrl;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: highlight ? PungutColors.softGreen : null,
      child: ListTile(
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '${entry.rank}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: medal ?? PungutColors.muted,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => openUserProfile(context, entry.userId),
              child: CircleAvatar(
                backgroundColor: PungutColors.softGreen,
                foregroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: Text(
                  entry.initials,
                  style: const TextStyle(color: PungutColors.green),
                ),
              ),
            ),
          ],
        ),
        title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${entry.cleanups} cleanups · ${entry.impactKg.toStringAsFixed(2)} kg',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.points} pts',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: PungutColors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 48, color: PungutColors.muted),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
