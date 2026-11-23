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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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
