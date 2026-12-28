import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/core/theme.dart';
import 'package:pungut/modules/activity/feed_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

List<Map<String, dynamic>> mockActivitiesJson() => [
  {
    'id': 1,
    'user_id': 10,
    'author_name': 'Kevin Ryan',
    'author_username': 'kevin',
    'author_avatar_url': null,
    'title': 'Bersih Pantai Ancol',
    'description': 'Mengumpulkan sampah plastik di sepanjang pantai.',
    'location': 'Pantai Ancol',
    'duration_minutes': 60,
    'waste_collected': 4.5,
    'volunteers_count': 3,
    'distance_covered': 1.5,
    'waste_category': 'plastic',
    'category_label': 'Plastik',
    'photo_url': null,
    'views_count': 12,
    'verification_status': 'not_required',
    'event_title': null,
    'like_count': 5,
    'comment_count': 2,
    'is_liked': true,
    'created_at': DateTime.now().toIso8601String(),
  },
];

Widget wrap(Widget child, http.Client client) {
  final session = Session(
    api: ApiClient(tokenProvider: () => 'token_dummy', client: client),
  );
  return ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp(theme: buildPungutTheme(), home: child),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('FeedPage menampilkan data aktivitas dari API', (tester) async {
    final client = MockClient((req) async {
      expect(req.url.path, '/api/activity/');
      return jsonResponse(mockActivitiesJson());
    });

    await tester.pumpWidget(wrap(const FeedPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Feed Aktivitas'), findsOneWidget);
    expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
    expect(find.text('Kevin Ryan'), findsOneWidget);
    expect(find.text('4.5 kg'), findsOneWidget);
    expect(find.text('60 menit'), findsOneWidget);
    expect(find.text('5 suka'), findsOneWidget);
    expect(find.text('2 komentar'), findsOneWidget);
  });

  testWidgets('mengetuk avatar feed membuka profil pemilik aktivitas', (
    tester,
  ) async {
    final requestedPaths = <String>[];
    final client = MockClient((req) async {
      requestedPaths.add(req.url.path);
      if (req.url.path == '/api/activity/') {
        return jsonResponse(mockActivitiesJson());
      }
      if (req.url.path == '/api/accounts/profile/10/preview/') {
        return jsonResponse({
          'id': 10,
          'username': 'kevin',
          'display_name': 'Kevin Ryan',
          'is_private': false,
          'is_following': false,
          'is_follow_request_pending': false,
        });
      }
      if (req.url.path == '/api/accounts/profile/10/') {
        return jsonResponse({
          'id': 10,
          'username': 'kevin',
          'display_name': 'Kevin Ryan',
          'bio': 'Relawan',
          'follower_count': 0,
          'following_count': 0,
        });
      }
      if (req.url.path == '/api/activity/users/10/') {
        return jsonResponse([]);
      }
      return jsonResponse({'detail': 'Not found'}, 404);
    });

    await tester.pumpWidget(wrap(const FeedPage(), client));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CircleAvatar).first);
    await tester.pumpAndSettle();

    expect(find.text('Kevin Ryan'), findsWidgets);
    expect(requestedPaths, contains('/api/accounts/profile/10/'));
  });

  testWidgets('FeedPage menampilkan status kosong saat tidak ada aktivitas', (
    tester,
  ) async {
    final client = MockClient((req) async {
      return jsonResponse([]);
    });

    await tester.pumpWidget(wrap(const FeedPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada aktivitas'), findsOneWidget);
    expect(find.textContaining('Jadilah relawan pertama'), findsOneWidget);
  });

  testWidgets('FeedPage menampilkan pesan error dan tombol coba lagi', (
    tester,
  ) async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      return calls == 1
          ? jsonResponse({'detail': 'Server sedang sibuk.'}, 500)
          : jsonResponse(mockActivitiesJson());
    });

    await tester.pumpWidget(wrap(const FeedPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Server sedang sibuk.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets(
    'FeedPage tetap menampilkan tombol Filter dan Reset Filter saat filter Mengikuti kosong',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'token_dummy',
        'auth_user': jsonEncode({
          'id': 1,
          'username': 'kevin',
          'display_name': 'Kevin',
          'is_admin': false,
        }),
      });

      final client = MockClient((req) async {
        if (req.url.path == '/api/auth/me/') {
          return jsonResponse({
            'id': 1,
            'username': 'kevin',
            'display_name': 'Kevin',
            'is_admin': false,
          });
        }
        if (req.url.queryParameters['scope'] == 'following') {
          return jsonResponse([]);
        }
        return jsonResponse(mockActivitiesJson());
      });

      final session = Session(
        api: ApiClient(tokenProvider: () => 'token_dummy', client: client),
      );
      await session.restore();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: session,
          child: MaterialApp(theme: buildPungutTheme(), home: const FeedPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bersih Pantai Ancol'), findsOneWidget);

      await tester.tap(find.textContaining('Filter'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mengikuti'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Terapkan Filter'));
      await tester.tap(find.text('Terapkan Filter'));
      await tester.pumpAndSettle();

      expect(
        find.text('Tidak ada aktivitas yang cocok dengan filter.'),
        findsOneWidget,
      );
      expect(find.text('Reset Filter'), findsOneWidget);
      expect(find.textContaining('Filter'), findsWidgets);

      await tester.tap(find.text('Reset Filter'));
      await tester.pumpAndSettle();

      expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
    },
  );

  testWidgets('FeedPage pencarian dan filter minimal sampah bekerja', (
    tester,
  ) async {
    final items = [
      ...mockActivitiesJson(),
      {
        'id': 2,
        'user_id': 11,
        'author_name': 'Adit',
        'author_username': 'adit',
        'author_avatar_url': null,
        'title': 'Bersih Sungai Ciliwung',
        'description': 'Angkut sampah sungai.',
        'location': 'Sungai Ciliwung',
        'duration_minutes': 45,
        'waste_collected': 12.5,
        'volunteers_count': 5,
        'distance_covered': 2.0,
        'waste_category': 'plastic',
        'category_label': 'Plastik',
        'photo_url': null,
        'views_count': 5,
        'verification_status': 'not_required',
        'event_title': null,
        'like_count': 1,
        'comment_count': 0,
        'is_liked': false,
        'created_at': DateTime.now().toIso8601String(),
      },
    ];
    final client = MockClient((req) async => jsonResponse(items));

    await tester.pumpWidget(wrap(const FeedPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
    expect(find.text('Bersih Sungai Ciliwung'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Ciliwung');
    await tester.pumpAndSettle();

    expect(find.text('Bersih Sungai Ciliwung'), findsOneWidget);
    expect(find.text('Bersih Pantai Ancol'), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
    expect(find.text('Bersih Sungai Ciliwung'), findsOneWidget);

    await tester.tap(find.textContaining('Filter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('≥ 5 kg'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Terapkan Filter'));
    await tester.tap(find.text('Terapkan Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Bersih Sungai Ciliwung'), findsOneWidget);
    expect(find.text('Bersih Pantai Ancol'), findsNothing);
  });

  testWidgets('Tombol Ikuti/Batal Ikuti di profil publik memperbarui state', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token_dummy',
      'auth_user': jsonEncode({
        'id': 1,
        'username': 'budi',
        'display_name': 'Budi',
        'is_admin': false,
      }),
    });

    var following = false;
    var followerCount = 0;

    final client = MockClient((req) async {
      if (req.url.path == '/api/auth/me/') {
        return jsonResponse({
          'id': 1,
          'username': 'budi',
          'display_name': 'Budi',
          'is_admin': false,
        });
      }
      if (req.url.path == '/api/activity/') {
        return jsonResponse(mockActivitiesJson());
      }
      if (req.url.path == '/api/accounts/profile/10/preview/') {
        return jsonResponse({
          'id': 10,
          'username': 'kevin',
          'display_name': 'Kevin Ryan',
          'is_private': false,
          'is_following': following,
          'is_follow_request_pending': false,
        });
      }
      if (req.url.path == '/api/accounts/profile/10/') {
        return jsonResponse({
          'id': 10,
          'username': 'kevin',
          'display_name': 'Kevin Ryan',
          'bio': 'Relawan',
          'follower_count': followerCount,
          'following_count': 0,
          'is_following': following,
        });
      }
      if (req.url.path == '/api/accounts/profile/10/follow/') {
        following = !following;
        followerCount = following ? 1 : 0;
        return jsonResponse({
          'is_following': following,
          'follower_count': followerCount,
        });
      }
      if (req.url.path == '/api/activity/users/10/') {
        return jsonResponse([]);
      }
      return jsonResponse({'detail': 'Not found'}, 404);
    });

    final session = Session(
      api: ApiClient(tokenProvider: () => 'token_dummy', client: client),
    );
    await session.restore();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MaterialApp(theme: buildPungutTheme(), home: const FeedPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CircleAvatar).first);
    await tester.pumpAndSettle();

    expect(find.text('Ikuti'), findsOneWidget);
    expect(find.text('0'), findsWidgets);

    await tester.tap(find.text('Ikuti'));
    await tester.pumpAndSettle();

    expect(find.text('Batal Ikuti'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
  });
}
