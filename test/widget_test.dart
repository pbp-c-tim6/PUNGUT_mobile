import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Session dengan server palsu, supaya test tidak butuh internet.
Session fakeSession() {
  final client = MockClient((request) async {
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
    await tester.pumpWidget(PungutApp(session: fakeSession()));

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
    expect(find.byTooltip('Pengaturan'), findsOneWidget);

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar dari akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Kamu belum masuk'), findsOneWidget);
  });
}
