import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/core/theme.dart';
import 'package:pungut/modules/gamification/admin_dashboard_page.dart';
import 'package:pungut/modules/gamification/badges_page.dart';
import 'package:pungut/modules/gamification/dashboard_page.dart';
import 'package:pungut/modules/gamification/leaderboard_page.dart';
import 'package:pungut/modules/gamification/moderation_page.dart';
import 'package:pungut/modules/gamification/notifications_page.dart';
import 'package:pungut/modules/gamification/users_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResponse(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> leaderboardJson(String period) => {
      'period': period,
      'needs_neighborhood': period == 'neighborhood',
      'participant_count': period == 'all' ? 2 : 1,
      'total_waste_kg': 14.5,
      'total_points': 14,
      'results': [
        {
          'rank': 1,
          'user_id': 1,
          'username': 'ana',
          'name': 'Ana Putri',
          'avatar_url': null,
          'cleanups': 3,
          'impact_kg': 10.5,
          'points': 10,
        },
        if (period == 'all')
          {
            'rank': 2,
            'user_id': 2,
            'username': 'budi',
            'name': 'Budi Santoso',
            'avatar_url': null,
            'cleanups': 1,
            'impact_kg': 4.0,
            'points': 4,
          },
      ],
    };

Widget wrap(Widget child, http.Client client) {
  final session = Session(api: ApiClient(tokenProvider: () => 'tok', client: client));
  return ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp(theme: buildPungutTheme(), home: Scaffold(body: child)),
  );
}

const streakJson = {
  'current': 0,
  'building': 2,
  'longest': 0,
  'min_weeks': 3,
  'active_this_week': true,
  'stage_label': 'Biji',
  'next_label': 'Tunas',
  'weeks_to_next': 1,
};

const firstPickup = {
  'name': 'First pickup',
  'description': 'Selesaikan clean-up pertamamu',
  'tone': 1,
  'target': 1,
  'current': 1,
  'unit': 'clean-up',
  'earned': true,
};

const century = {
  'name': 'Century club',
  'description': 'Kumpulkan total 100 kg',
  'tone': 1,
  'target': 100,
  'current': 30.5,
  'unit': 'kg',
  'earned': false,
};

const earlyBird = {
  'name': 'Early bird',
  'description': 'Ikuti 10 clean-up pagi',
  'tone': 4,
  'target': 10,
  'current': null,
  'unit': 'event',
  'earned': false,
};

const reportJson = {
  'id': 7,
  'title': '',
  'location_name': 'Kali Ciliwung',
  'description': 'Banyak plastik',
  'cleanup_notes': '',
  'category_label': 'Sungai / Pantai',
  'urgency': 'high',
  'urgency_label': 'Mendesak',
  'reporter': 'ana',
  'collected_weight_kg': 3.0,
  'photo_url': null,
  'created_at': '2026-11-30T08:00:00Z',
  'reviewed_by': null,
  'reviewed_at': null,
};

Map<String, dynamic> moderationJson(Uri url, {bool empty = false}) {
  final status = url.queryParameters['status']!;
  return {
    'status': status,
    'sort': url.queryParameters['sort'],
    'counts': {'pending': empty ? 0 : 1, 'high': 0, 'rejected': 0, 'resolved': 0},
    'average_age': '2j 5m',
    'reviewed_today': 0,
    'is_queue': status == 'pending' || status == 'high',
    'results': [if (!empty && status == 'pending') reportJson],
  };
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final isAdmin in [true, false]) {
    testWidgets('tombol dashboard admin, is_admin=$isAdmin', (tester) async {
      final client = MockClient((req) async => switch (req.url.path) {
            '/api/auth/token/' => jsonResponse({
                'token': 'tok',
                'user': {'id': 1, 'username': 'sabri', 'display_name': 'Sabri', 'is_admin': isAdmin},
              }),
            '/api/gamification/admin/summary/' => jsonResponse({
                'active_members': 12,
                'new_members': 2,
                'open_reports': 1,
                'new_reports': 1,
                'upcoming_events': 3,
                'new_events': 0,
                'resolution_rate': 50,
                'total_reports': 2,
                'week': [
                  {'label': 'Sen', 'count': 0, 'is_today': true},
                ],
                'report_status': [
                  {'label': 'Resolved', 'count': 1, 'percent': 50},
                ],
                'attention': [reportJson],
              }),
            _ => jsonResponse(leaderboardJson('month')),
          });
      final session = Session(api: ApiClient(tokenProvider: () => 'tok', client: client));
      await session.login('sabri', 'x');
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: Scaffold(body: LeaderboardPage())),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Admin'), isAdmin ? findsOneWidget : findsNothing);
      if (!isAdmin) return;

      await tester.tap(find.text('Dashboard Admin'));
      await tester.pumpAndSettle();
      expect(find.text('12'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Kali Ciliwung'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sen'), 200);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dashboard admin sama dengan web: persen, berat, lalu hapus konten', (tester) async {
    final posts = <http.Request>[];
    var deleted = false;
    final client = MockClient((req) async {
      if (req.method == 'POST') {
        posts.add(req);
        deleted = true;
        return jsonResponse({
          'detail': 'Komentar "Iklan judi" dihapus.',
          'counts': {'activity': 1, 'comment': 0, 'event_comment': 0},
        });
      }
      return switch (req.url.path) {
        '/api/gamification/admin/summary/' => jsonResponse({
            'active_members': 12,
            'new_members': 2,
            'open_reports': 1,
            'new_reports': 1,
            'upcoming_events': 3,
            'new_events': 0,
            'resolution_rate': 50,
            'total_reports': 2,
            'week': [
              {'label': 'Sen', 'count': 2, 'is_today': true},
            ],
            'report_status': [
              {'label': 'Resolved', 'count': 1, 'percent': 50},
            ],
            'attention': [reportJson],
          }),
        '/api/gamification/admin/content/' => jsonResponse({
            'type': req.url.queryParameters['type'],
            'query': '',
            'kinds': [
              {'key': 'activity', 'label': 'Aktivitas', 'count': 1},
              {'key': 'comment', 'label': 'Komentar', 'count': deleted ? 0 : 1},
              {'key': 'event_comment', 'label': 'Komentar event', 'count': 0},
            ],
            'reasons': {'spam': 'spam', 'other': 'melanggar aturan komunitas'},
            'page': 1,
            'num_pages': 1,
            'results': [
              if (req.url.queryParameters['type'] == 'comment' && !deleted)
                {
                  'id': 5,
                  'text': 'Iklan judi',
                  'detail': '',
                  'where': 'Sapu Kali',
                  'author_username': 'ana',
                  'author_name': 'Ana Putri',
                  'created_at': '2026-12-01T08:00:00Z',
                  'can_delete': true,
                },
            ],
          }),
        _ => jsonResponse({'detail': 'Not found.'}, 404),
      };
    });

    await tester.pumpWidget(wrap(const AdminDashboardPage(), client));
    await tester.pumpAndSettle();
    expect(find.text('Export'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1 · 50%'), 200);
    await tester.scrollUntilVisible(find.textContaining('3.00 kg'), 200);

    await tester.scrollUntilVisible(find.text('Konten'), -200);
    await tester.tap(find.text('Konten'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada konten.'), findsOneWidget);
    await tester.tap(find.text('Komentar (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Iklan judi'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Melanggar aturan komunitas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(posts.single.url.path, '/api/gamification/admin/content/comment/5/delete/');
    expect(jsonDecode(posts.single.body), {'reason': 'other'});
    expect(find.text('Iklan judi'), findsNothing);
    expect(find.text('Komentar (0)'), findsOneWidget);
  });

  testWidgets('moderasi: koreksi berat lalu verifikasi', (tester) async {
    final posts = <http.Request>[];
    final client = MockClient((req) async {
      if (req.method == 'POST') {
        posts.add(req);
        return jsonResponse({'detail': 'Laporan LP-7 diverifikasi.'});
      }
      return jsonResponse(moderationJson(req.url, empty: posts.isNotEmpty));
    });

    await tester.pumpWidget(wrap(const ModerationPage(), client));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu (1)'), findsOneWidget);
    expect(find.text('Banyak plastik'), findsOneWidget);

    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();
    expect(find.text('3.00'), findsOneWidget);
    for (final invalid in ['0', 'NaN', '5001']) {
      await tester.enterText(find.byType(TextFormField), invalid);
      await tester.tap(find.text('Simpan verifikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Isi berat 0,01 sampai 5000 kg.'), findsOneWidget);
    }
    expect(posts, isEmpty);

    await tester.enterText(find.byType(TextFormField), '4,25');
    await tester.tap(find.text('Simpan verifikasi'));
    await tester.pumpAndSettle();
    expect(posts.single.url.path, '/api/gamification/admin/moderation/7/verify/');
    expect(jsonDecode(posts.single.body), {'collected_weight_kg': '4.25'});
    expect(find.text('Laporan LP-7 diverifikasi.'), findsOneWidget);
    expect(find.text('Tidak ada laporan di kategori ini.'), findsOneWidget);
  });

  testWidgets('moderasi: tolak perlu konfirmasi dan error server tampil', (tester) async {
    final posts = <String>[];
    final client = MockClient((req) async {
      if (req.method == 'POST') {
        posts.add(req.url.path);
        return jsonResponse({'detail': 'Kamu tidak dapat memverifikasi laporanmu sendiri.'}, 403);
      }
      return jsonResponse(moderationJson(req.url));
    });

    await tester.pumpWidget(wrap(const ModerationPage(), client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(posts, isEmpty);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tolak laporan'));
    await tester.pumpAndSettle();
    expect(posts, ['/api/gamification/admin/moderation/7/reject/']);
    expect(find.textContaining('laporanmu sendiri'), findsOneWidget);
    expect(find.text('Kali Ciliwung'), findsOneWidget);

    await tester.tap(find.text('Ditolak (0)'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada laporan di kategori ini.'), findsOneWidget);
  });

  testWidgets('kelola user: cari, blokir dengan konfirmasi, filter diblokir', (tester) async {
    Map<String, dynamic> user(int id, String username, {bool active = true, bool staff = false}) => {
          'id': id,
          'username': username,
          'display_name': '',
          'email': '$username@x.id',
          'neighborhood': '',
          'is_active': active,
          'is_staff': staff,
          'date_joined': '2026-11-01T08:00:00Z',
          'report_count': 2,
          'event_count': 0,
        };
    var anaActive = true;
    Map<String, int> counts() => {'total': 2, 'active': anaActive ? 2 : 1, 'banned': anaActive ? 0 : 1};
    final gets = <Uri>[];
    final posts = <String>[];
    final client = MockClient((req) async {
      if (req.method == 'POST') {
        posts.add(req.url.path);
        anaActive = false;
        return jsonResponse({
          'detail': 'ana diblokir dan tidak bisa login lagi.',
          'user': user(2, 'ana', active: false),
          'counts': counts(),
        });
      }
      gets.add(req.url);
      final status = req.url.queryParameters['status']!;
      final q = req.url.queryParameters['q']!;
      final rows = [user(1, 'admin', staff: true), user(2, 'ana', active: anaActive)].where((u) =>
          (u['username'] as String).contains(q) && (status == 'all' || (status == 'active') == u['is_active']));
      return jsonResponse({
        'query': q,
        'status': status,
        'counts': counts(),
        'page': 1,
        'num_pages': 1,
        'results': rows.toList(),
      });
    });

    await tester.pumpWidget(wrap(const UsersPage(), client));
    await tester.pumpAndSettle();
    expect(find.text('Semua (2)'), findsOneWidget);
    expect(find.text('Blokir'), findsOneWidget); // admin tidak punya tombol

    await tester.enterText(find.byType(TextField), ' zzz ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(gets.last.queryParameters['q'], 'zzz');
    expect(find.text('Tidak ada user yang cocok dengan "zzz".'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Blokir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(posts, isEmpty);

    await tester.tap(find.text('Blokir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Blokir'));
    await tester.pumpAndSettle();
    expect(posts, ['/api/gamification/admin/users/2/toggle-active/']);
    expect(find.text('ana diblokir dan tidak bisa login lagi.'), findsOneWidget);
    expect(find.text('Aktifkan'), findsOneWidget);
    expect(find.text('Diblokir (1)'), findsOneWidget);

    await tester.tap(find.text('Diblokir (1)'));
    await tester.pumpAndSettle();
    expect(gets.last.queryParameters['status'], 'banned');
    expect(find.text('ana'), findsOneWidget);
  });

  testWidgets('badges menampilkan progres dan badge tanpa data', (tester) async {
    final client = MockClient((_) async => jsonResponse({
          'earned_count': 1,
          'total_count': 3,
          'percent': 33,
          'next_badge': century,
          'streak': streakJson,
          'results': [firstPickup, century, earlyBird],
        }));

    await tester.pumpWidget(wrap(const BadgesView(), client));
    await tester.pumpAndSettle();

    expect(find.text('1 dari 3 lencana diperoleh'), findsOneWidget);
    expect(find.text('Membangun 2/3'), findsOneWidget);
    expect(find.text('30.5 / 100 kg'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Segera hadir'), 200);
    expect(find.text('Segera hadir'), findsOneWidget);
  });

  testWidgets('dashboard menampilkan ringkasan milik user', (tester) async {
    final client = MockClient((req) async {
      expect(req.url.path, '/api/gamification/me/');
      return jsonResponse({
        'total_kg': 12.5,
        'cleanups': 4,
        'pending_reports': 1,
        'joined_count': 2,
        'rank': 3,
        'leader_count': 9,
        'streak': streakJson,
        'earned_count': 1,
        'badge_total': 12,
        'earned_badges': [firstPickup],
        'upcoming_events': [
          {'id': 1, 'title': 'Bersih Pantai', 'event_date': '2026-12-01T08:00:00Z', 'location_name': 'Ancol'},
        ],
        'recent_activities': [
          {'id': 1, 'title': '', 'created_at': '2026-11-20T08:00:00Z', 'duration_minutes': 45, 'verification_status': 'pending'},
        ],
      });
    });

    await tester.pumpWidget(wrap(const DashboardView(), client));
    await tester.pumpAndSettle();

    expect(find.text('12.5 kg'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);
    expect(find.text('1 menunggu verifikasi'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Aktivitas clean-up'), 200);
    expect(find.textContaining('Menunggu verifikasi'), findsOneWidget);
  });

  testWidgets('leaderboard menampilkan data API dan bisa ganti periode', (tester) async {
    final periods = <String>[];
    final client = MockClient((req) async {
      final period = req.url.queryParameters['period']!;
      periods.add(period);
      return jsonResponse(leaderboardJson(period));
    });

    await tester.pumpWidget(wrap(const LeaderboardPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Ana Putri'), findsOneWidget);
    expect(find.text('14.5 kg'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsNothing);

    await tester.tap(find.text('Semua Periode'));
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);

    await tester.tap(find.text('Lingkungan Saya'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Masuk untuk melihat peringkat'), findsOneWidget);

    expect(periods, ['month', 'all', 'neighborhood']);
  });

  testWidgets('leaderboard: podium 3 besar, baris sisanya, dan penjelasan penilaian', (tester) async {
    Map<String, dynamic> row(int rank, String name) => {
          'rank': rank,
          'user_id': rank,
          'username': 'u$rank',
          'name': name,
          'avatar_url': null,
          'cleanups': rank,
          'impact_kg': 10.0 - rank,
          'points': 10 - rank,
        };
    final client = MockClient((req) async => jsonResponse({
          'period': 'month',
          'needs_neighborhood': false,
          'participant_count': 4,
          'total_waste_kg': 30.0,
          'total_points': 30,
          'results': [row(1, 'Maya Kim'), row(2, 'Alex Chen'), row(3, 'Lily Reed'), row(4, 'Rina Shah')],
        }));

    await tester.pumpWidget(wrap(const LeaderboardPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Papan Peringkat Komunitas'), findsOneWidget);
    // Juara 2 di kiri, 1 di tengah, 3 di kanan.
    double x(String name) => tester.getCenter(find.text(name)).dx;
    expect(x('Alex Chen'), lessThan(x('Maya Kim')));
    expect(x('Maya Kim'), lessThan(x('Lily Reed')));
    expect(find.text('9 pts · 9.00 kg'), findsOneWidget); // poin dan berat Maya di podium
    await tester.scrollUntilVisible(
      find.text('Rina Shah'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rina Shah'), findsOneWidget); // peringkat 4 tetap di daftar
    expect(find.text('#4'), findsNothing); // nomor polos, seperti di web
    expect(find.text('4 cleanups · 6.00 kg'), findsOneWidget);
    expect(find.text('Lencana'), findsNothing); // tab Lencana hanya untuk user login

    await tester.tap(find.text('Cara kerja penilaian?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Setiap 1 kg bernilai 1 poin'), findsOneWidget);
  });

  testWidgets('jawaban periode lama tidak menimpa periode baru', (tester) async {
    final month = Completer<http.Response>();
    final client = MockClient((req) {
      final period = req.url.queryParameters['period']!;
      return period == 'month' ? month.future : Future.value(jsonResponse(leaderboardJson(period)));
    });

    await tester.pumpWidget(wrap(const LeaderboardPage(), client));
    await tester.pump();
    await tester.tap(find.text('Semua Periode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Budi Santoso'), findsOneWidget);

    month.complete(jsonResponse(leaderboardJson('month')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Budi Santoso'), findsOneWidget);
  });

  testWidgets('leaderboard menampilkan error dan tombol coba lagi', (tester) async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      return calls == 1
          ? jsonResponse({'detail': 'Server sedang sibuk.'}, 500)
          : jsonResponse(leaderboardJson('month'));
    });

    await tester.pumpWidget(wrap(const LeaderboardPage(), client));
    await tester.pumpAndSettle();
    expect(find.text('Server sedang sibuk.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Ana Putri'), findsOneWidget);
  });

  testWidgets('notifikasi: tap menandai dibaca, tombol tandai semua', (tester) async {
    final posts = <String>[];
    var readAll = false;
    final client = MockClient((req) async {
      if (req.method == 'POST') {
        posts.add(req.url.path);
        if (req.url.path.endsWith('read-all/')) {
          readAll = true;
          return jsonResponse({'updated': 1, 'unread_count': 0});
        }
        return jsonResponse({});
      }
      return jsonResponse({
        'filter': 'all',
        'unread_count': readAll ? 0 : 2,
        'results': [
          for (final id in [1, 2])
            {
              'id': id,
              'category': 'event',
              'category_label': 'Event',
              'title': 'Notif $id',
              'message': '',
              'url': '',
              'is_read': readAll,
              'created_at': DateTime.now().toUtc().toIso8601String(),
            },
        ],
      });
    });

    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider.value(
        value: Session(api: ApiClient(tokenProvider: () => 'tok', client: client)),
        child: const NotificationsPage(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Belum dibaca 2'), findsOneWidget);

    await tester.tap(find.text('Notif 1'));
    await tester.pumpAndSettle();
    expect(posts, ['/api/gamification/notifications/1/read/']);
    expect(find.text('Belum dibaca 1'), findsOneWidget);

    expect(find.text('HARI INI'), findsOneWidget);
    expect(find.text('EV'), findsWidgets);
    await tester.tap(find.text('Tandai semua dibaca'));
    await tester.pumpAndSettle();
    expect(posts.last, '/api/gamification/notifications/read-all/');
    expect(find.text('1 notifikasi ditandai dibaca.'), findsOneWidget);
    expect(find.text('Belum dibaca'), findsOneWidget);
  });
}
