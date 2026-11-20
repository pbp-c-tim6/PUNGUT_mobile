import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/core/theme.dart';
import 'package:pungut/modules/events/events_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

Widget eventsApp(http.Client client) {
  final session = Session(
    api: ApiClient(tokenProvider: () => null, client: client),
  );
  return ChangeNotifierProvider.value(
    value: session,
    child: MaterialApp(
      theme: buildPungutTheme(),
      home: const Scaffold(body: EventsPage()),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('memuat dan menampilkan event dari API', (tester) async {
    http.Request? received;
    final client = MockClient((request) async {
      received = request;
      return jsonResponse([
        {
          'id': 8,
          'title': 'Bersih Pantai Ancol',
          'description': 'Kumpul di pintu timur dan bawa botol minum.',
          'location_name': 'Pantai Ancol, Jakarta Utara',
          'latitude': '-6.125000',
          'longitude': '106.830000',
          'event_date': '2026-11-21T08:30:00+07:00',
          'event_end': '2026-11-21T11:00:00+07:00',
          'quota': 25,
          'category': 'beach',
          'category_label': 'Pantai',
          'lifecycle_status': 'not_started',
          'lifecycle_status_label': 'Belum Dimulai',
          'organizer': 'michelle',
        },
      ]);
    });

    await tester.pumpWidget(eventsApp(client));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(received?.method, 'GET');
    expect(received?.url.path, '/api/events/');
    expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
    expect(find.text('Pantai'), findsOneWidget);
    expect(find.text('Pantai Ancol, Jakarta Utara'), findsOneWidget);
    expect(find.text('Penyelenggara: michelle'), findsOneWidget);
    expect(find.text('Kuota 25 volunteer'), findsOneWidget);
    expect(
      find.text('Kumpul di pintu timur dan bawa botol minum.'),
      findsOneWidget,
    );
  });

  testWidgets('menampilkan empty state ketika API tidak punya event', (
    tester,
  ) async {
    final client = MockClient((_) async => jsonResponse([]));

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada event clean-up yang tersedia.'),
      findsOneWidget,
    );
    expect(find.text('Muat ulang'), findsOneWidget);
  });

  testWidgets('menampilkan error dan retry berhasil memuat event', (
    tester,
  ) async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      if (requests == 1) {
        return jsonResponse({'detail': 'Server sedang sibuk.'}, 503);
      }
      return jsonResponse([
        {'title': 'Aksi Bersih Taman'},
      ]);
    });

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();
    expect(find.text('Server sedang sibuk.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(requests, 2);
    expect(find.text('Aksi Bersih Taman'), findsOneWidget);
    expect(find.text('Lokasi belum dicantumkan'), findsOneWidget);
    expect(find.text('Jadwal belum ditentukan'), findsOneWidget);
  });

  testWidgets('menangani bentuk response yang tidak sesuai tanpa crash', (
    tester,
  ) async {
    final client = MockClient((_) async => jsonResponse({'events': []}));

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();

    expect(
      find.text('Data event dari server tidak dapat dibaca.'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('kartu event tidak overflow pada layar ponsel sempit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = MockClient(
      (_) async => jsonResponse([
        {
          'title': 'Aksi Bersih Lingkungan Bersama Komunitas Jakarta Utara',
          'description':
              'Kegiatan membersihkan area taman dan saluran air bersama warga.',
          'location_name': 'Taman Kota Jakarta Utara dekat halte utama',
          'organizer': 'komunitas-peduli-lingkungan',
          'quota': 30,
        },
      ]),
    );

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.text('Aksi Bersih Lingkungan Bersama Komunitas Jakarta Utara'),
      findsOneWidget,
    );
  });
}
