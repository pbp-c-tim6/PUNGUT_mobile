import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/main.dart';
import 'package:pungut/modules/accounts/screens/profile_page.dart';
import 'package:pungut/modules/accounts/screens/settings_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Session dengan server palsu, supaya test tidak butuh internet.
Session fakeSession([List<http.Request>? requests]) {
  var followRequestPending = false;
  final client = MockClient((request) async {
    requests?.add(request);
    if (request.url.path == '/api/auth/token/') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['password'] != 'benar') {
        return http.Response(
          jsonEncode({
            'non_field_errors': ['Username atau password salah.'],
          }),
          400,
        );
      }
      return http.Response(
        jsonEncode({
          'token': 'abc123',
          'user': {
            'id': 1,
            'username': 'budi',
            'display_name': 'Budi',
            'is_admin': false,
          },
        }),
        200,
      );
    }
    if (request.url.path == '/api/auth/logout/') return http.Response('', 204);
    if (request.url.path == '/api/accounts/settings/' &&
        request.method == 'GET') {
      return http.Response(
        jsonEncode({
          'is_private': false,
          'notify_new_followers': true,
          'notify_comments': true,
          'notify_event_activity': true,
          'notify_activity_reviews': true,
          'notify_report_reviews': true,
          'notify_event_reminders': true,
        }),
        200,
      );
    }
    if (request.url.path == '/api/accounts/settings/' &&
        request.method == 'PATCH') {
      return http.Response(request.body, 200);
    }
    if (request.url.path == '/api/accounts/profile/1/') {
      return http.Response(
        jsonEncode({
          'id': 1,
          'username': 'budi',
          'display_name': 'Budi',
          'bio': 'Suka membersihkan taman.',
          'follower_count': 3,
          'following_count': 2,
          'profile_picture_url': 'https://example.com/profile-picture.png',
        }),
        200,
      );
    }
    if (request.url.path == '/api/accounts/profile/2/preview/') {
      return http.Response(
        jsonEncode({
          'id': 2,
          'username': 'member',
          'display_name': 'Example Member',
          'is_private': true,
          'is_following': false,
          'is_follow_request_pending': followRequestPending,
        }),
        200,
      );
    }
    if (request.url.path == '/api/accounts/profile/2/follow/' &&
        request.method == 'POST') {
      followRequestPending = true;
      return http.Response(
        jsonEncode({'is_following': false, 'follower_count': 0}),
        200,
      );
    }
    if (request.url.path == '/api/accounts/profile/2/') {
      return http.Response(
        jsonEncode({'detail': 'This profile is private.'}),
        403,
      );
    }
    if (request.url.path == '/api/accounts/profile/1/followers/') {
      return http.Response(
        jsonEncode([
          {
            'id': 2,
            'username': 'ana',
            'display_name': 'Ana',
            'profile_picture_url': null,
          },
        ]),
        200,
      );
    }
    if (request.url.path == '/api/activity/users/1/') {
      return http.Response(
        jsonEncode([
          {
            'id': 11,
            'user_id': 1,
            'author_name': 'Budi',
            'author_username': 'budi',
            'title': 'Bersihkan taman',
            'description': 'Memungut sampah di taman.',
            'location': 'Taman kota',
            'duration_minutes': 45,
            'waste_collected': 2.5,
            'volunteers_count': 1,
            'distance_covered': 1.0,
            'waste_category': 'mixed',
            'category_label': 'Campuran',
            'views_count': 0,
            'verification_status': 'verified',
            'like_count': 0,
            'comment_count': 0,
            'is_liked': false,
            'created_at': '2026-12-08T10:00:00Z',
          },
        ]),
        200,
      );
    }
    if (request.url.path == '/api/events/users/1/') {
      return http.Response(
        jsonEncode([
          {
            'id': 4,
            'title': 'Aksi bersih sungai',
            'description': 'Bersih-bersih bersama.',
            'creator_name': 'Budi',
            'location_name': 'Sungai Ciliwung',
            'event_date': '2026-12-20T08:00:00Z',
            'status': 'published',
            'lifecycle_status': 'upcoming',
          },
        ]),
        200,
      );
    }
    if (request.url.path == '/api/gamification/users/1/badges/') {
      return http.Response(
        jsonEncode({
          'earned_count': 1,
          'total_count': 1,
          'next_badge': null,
          'streak': {
            'current': 2,
            'building': 2,
            'longest': 2,
            'min_weeks': 1,
            'active_this_week': true,
            'stage_label': 'Pemula',
            'next_label': 'Aktif',
            'weeks_to_next': 0,
          },
          'results': [
            {
              'name': 'Penjaga Taman',
              'description': 'Selesaikan aktivitas pertama.',
              'target': 1,
              'current': 1,
              'unit': 'aktivitas',
              'earned': true,
            },
          ],
        }),
        200,
      );
    }
    return http.Response(jsonEncode({'detail': 'Not found.'}), 404);
  });
  return Session(
    api: ApiClient(tokenProvider: () => null, client: client),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('navigasi bawah menampilkan halaman tiap modul', (tester) async {
    await tester.pumpWidget(PungutApp(session: fakeSession()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Feed Aktivitas'), findsOneWidget);

    await tester.tap(find.text('Event'));
    await tester.pumpAndSettle();
    expect(find.text('Bersihkan sekitar, mulai bersama'), findsOneWidget);

    await tester.tap(find.text('Peringkat').last);
    await tester.pumpAndSettle();
    expect(find.text('Bulan ini'), findsOneWidget);
  });

  testWidgets('shell, Event, dan Laporan muat pada viewport ponsel umum', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in const [
      Size(320, 640),
      Size(360, 800),
      Size(393, 852),
      Size(430, 932),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        PungutApp(key: ValueKey(size), session: fakeSession()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Feed viewport $size');

      await tester.tap(find.text('Event'));
      await tester.pumpAndSettle();
      final eventLayoutError = tester.takeException();
      expect(eventLayoutError, isNull, reason: 'Event viewport $size');

      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();
      final reportLayoutError = tester.takeException();
      expect(reportLayoutError, isNull, reason: 'Laporan viewport $size');
    }
  });

  testWidgets('login lalu logout dari tab Profil', (tester) async {
    final requests = <http.Request>[];
    await tester.pumpWidget(PungutApp(session: fakeSession(requests)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Kamu belum masuk'), findsOneWidget);
    expect(find.byTooltip('Notifikasi'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'budi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'salah',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Username atau password salah.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'benar',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Suka membersihkan taman.'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Bersihkan taman'), findsOneWidget);
    expect(find.text('2.5 kg'), findsOneWidget);

    await tester.tap(find.text('Ubah banner'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah banner profil'), findsOneWidget);
    expect(find.text('Pilih foto dari galeri'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Event').first);
    await tester.pumpAndSettle();
    expect(find.text('Aksi bersih sungai'), findsOneWidget);

    await tester.tap(find.text('Lencana'));
    await tester.pumpAndSettle();
    expect(find.text('Penjaga Taman'), findsOneWidget);
    await tester.tap(find.text('Aktivitas').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pengikut').first);
    await tester.pumpAndSettle();
    expect(find.text('Mengikuti'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pengaturan'), findsOneWidget);

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is NetworkImage &&
            (widget.image as NetworkImage).url ==
                'https://example.com/profile-picture.png',
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Privasi'));
    await tester.tap(find.text('Privasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/accounts/settings/' &&
            request.method == 'PATCH' &&
            jsonDecode(request.body)['is_private'] == true,
      ),
      isTrue,
    );
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Notifikasi'));
    await tester.tap(find.text('Notifikasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SwitchListTile, 'Aktivitas event'));
    await tester.pumpAndSettle();
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/accounts/settings/' &&
            request.method == 'PATCH' &&
            jsonDecode(request.body)['notify_event_activity'] == false,
      ),
      isTrue,
    );
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar dari akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Kamu belum masuk'), findsOneWidget);
  });

  testWidgets('lonceng menampilkan jumlah notifikasi belum dibaca', (
    tester,
  ) async {
    var unread = 3;
    final client = MockClient((request) async {
      if (request.url.path == '/api/auth/token/') {
        return http.Response(
          jsonEncode({
            'token': 'abc123',
            'user': {'id': 1, 'username': 'budi', 'is_admin': false},
          }),
          200,
        );
      }
      if (request.url.path == '/api/gamification/notifications/') {
        return http.Response(
          jsonEncode({'unread_count': unread, 'results': []}),
          200,
        );
      }
      return http.Response(jsonEncode({'detail': 'Not found.'}), 404);
    });
    final session = Session(
      api: ApiClient(tokenProvider: () => null, client: client),
    );
    await tester.pumpWidget(PungutApp(session: session));
    await tester.pumpAndSettle();
    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('3'), findsNothing);

    await session.login('budi', 'benar');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifikasi, 3 belum dibaca'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    // Setelah halaman notifikasi ditutup, angka dimuat ulang.
    unread = 12;
    await tester.tap(find.byTooltip('Notifikasi, 3 belum dibaca'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('private profile shows preview and sends a follow request', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final session = fakeSession(requests);
    await session.login('budi', 'benar');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: Scaffold(body: ProfilePage(userId: 2))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Example Member'), findsOneWidget);
    expect(find.text('@member'), findsOneWidget);
    expect(
      find.text(
        'Profil bersifat privat sehingga hanya follower yang bisa lihat.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ikuti'), findsOneWidget);
    expect(find.text('Aktivitas terbaru'), findsNothing);
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/activity/users/2/' ||
            request.url.path == '/api/accounts/profile/2/',
      ),
      isFalse,
    );

    await tester.tap(find.text('Ikuti'));
    await tester.pumpAndSettle();

    expect(find.text('Permintaan terkirim'), findsOneWidget);
    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/accounts/profile/2/follow/' &&
            request.method == 'POST',
      ),
      isTrue,
    );
    expect(
      requests.any((request) => request.url.path == '/api/activity/users/2/'),
      isFalse,
    );
  });

  testWidgets('privacy setting switches the account to private', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final session = fakeSession(requests);
    await session.login('budi', 'benar');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privasi'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profil privat (hanya follower yang bisa melihat)'),
      findsOneWidget,
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/accounts/settings/' &&
            request.method == 'PATCH' &&
            jsonDecode(request.body)['is_private'] == true,
      ),
      isTrue,
    );
  });

  testWidgets('notification preferences load and patch one setting', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final session = fakeSession(requests);
    await session.login('budi', 'benar');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifikasi'));
    await tester.pumpAndSettle();

    expect(find.byType(SwitchListTile), findsNWidgets(6));
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Pengikut baru'),
          )
          .value,
      isTrue,
    );
    await tester.tap(
      find.widgetWithText(SwitchListTile, 'Komentar dan balasan'),
    );
    await tester.pumpAndSettle();

    expect(
      requests.any(
        (request) =>
            request.url.path == '/api/accounts/settings/' &&
            request.method == 'PATCH' &&
            jsonDecode(request.body)['notify_comments'] == false,
      ),
      isTrue,
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Aktivitas event'),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('registrasi memakai accounts endpoint lalu login', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/accounts/register/') {
        return http.Response(
          jsonEncode({'id': 2, 'username': 'ana', 'display_name': 'Ana'}),
          201,
        );
      }
      if (request.url.path == '/api/auth/token/') {
        return http.Response(
          jsonEncode({
            'token': 'registered-token',
            'user': {
              'id': 2,
              'username': 'ana',
              'display_name': 'Ana',
              'is_admin': false,
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'detail': 'Not found.'}), 404);
    });
    final session = Session(
      api: ApiClient(tokenProvider: () => null, client: client),
    );
    await tester.pumpWidget(PungutApp(session: session));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Ana');
    await tester.enterText(find.byType(TextFormField).at(1), 'ana');
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    final registrationRequests = requests
        .where(
          (request) =>
              request.url.path == '/api/accounts/register/' ||
              request.url.path == '/api/auth/token/',
        )
        .toList();
    expect(registrationRequests.map((request) => request.url.path), [
      '/api/accounts/register/',
      '/api/auth/token/',
    ]);
    expect(jsonDecode(registrationRequests.first.body), {
      'username': 'ana',
      'password': 'password123',
      'display_name': 'Ana',
    });
    expect(session.user?.username, 'ana');
  });
}
