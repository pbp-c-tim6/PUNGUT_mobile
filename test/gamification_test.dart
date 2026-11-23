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
import 'package:pungut/modules/gamification/badges_page.dart';
import 'package:pungut/modules/gamification/dashboard_page.dart';
import 'package:pungut/modules/gamification/leaderboard_page.dart';
import 'package:pungut/modules/gamification/notifications_page.dart';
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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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

    expect(find.text('1 dari 3 badge diperoleh'), findsOneWidget);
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

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Budi Santoso'), findsOneWidget);

    await tester.tap(find.text('Lingkungan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Masuk untuk melihat peringkat'), findsOneWidget);

    expect(periods, ['month', 'all', 'neighborhood']);
  });

  testWidgets('jawaban periode lama tidak menimpa periode baru', (tester) async {
    final month = Completer<http.Response>();
    final client = MockClient((req) {
      final period = req.url.queryParameters['period']!;
      return period == 'month' ? month.future : Future.value(jsonResponse(leaderboardJson(period)));
    });

    await tester.pumpWidget(wrap(const LeaderboardPage(), client));
    await tester.pump();
    await tester.tap(find.text('Semua'));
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

    expect(find.text('Belum dibaca (2)'), findsOneWidget);

    await tester.tap(find.text('Notif 1'));
    await tester.pumpAndSettle();
    expect(posts, ['/api/gamification/notifications/1/read/']);
    expect(find.text('Belum dibaca (1)'), findsOneWidget);

    await tester.tap(find.byTooltip('Tandai semua dibaca'));
    await tester.pumpAndSettle();
    expect(posts.last, '/api/gamification/notifications/read-all/');
    expect(find.text('1 notifikasi ditandai dibaca.'), findsOneWidget);
    expect(find.text('Belum dibaca'), findsOneWidget);
  });
}
