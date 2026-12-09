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
    expect(find.text('Pantai'), findsNWidgets(2));
    expect(find.text('Pantai Ancol, Jakarta Utara'), findsOneWidget);
    expect(find.text('0 dari 25 peserta · michelle'), findsOneWidget);
    expect(
      find.text('Kumpul di pintu timur dan bawa botol minum.'),
      findsOneWidget,
    );
  });

  testWidgets('empty state event tidak menampilkan tombol muat ulang', (
    tester,
  ) async {
    final client = MockClient((_) async => jsonResponse([]));

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada event yang tersedia saat ini.'),
      findsOneWidget,
    );
    expect(find.text('Muat ulang'), findsNothing);
  });

  testWidgets('empty state menjelaskan pencarian dan filter event', (
    tester,
  ) async {
    final queries = <Map<String, String>>[];
    final client = MockClient((request) async {
      queries.add(request.url.queryParameters);
      return jsonResponse([]);
    });

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Tebet');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Tidak ada event yang cocok dengan "Tebet". Coba kata kunci lain.',
      ),
      findsOneWidget,
    );
    expect(queries.last['q'], 'Tebet');

    await tester.tap(find.text('Pantai'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Tidak ada event yang cocok dengan pencarian dan filter saat ini. Coba ubah kata kunci atau filter.',
      ),
      findsOneWidget,
    );
    expect(queries.last['category'], 'beach');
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
        {'id': 1, 'title': 'Aksi Bersih Taman'},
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

  testWidgets('Event Saya tidak meminta data ketika pengguna belum login', (
    tester,
  ) async {
    final requestedPaths = <String>[];
    final client = MockClient((request) async {
      requestedPaths.add(request.url.path);
      return jsonResponse([]);
    });

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Event saya'));
    await tester.pumpAndSettle();

    expect(
      find.text('Login untuk melihat event yang kamu buat dan ikuti.'),
      findsOneWidget,
    );
    expect(requestedPaths, isNot(contains('/api/events/mine/')));
  });

  testWidgets('menangani bentuk response yang tidak sesuai tanpa crash', (
    tester,
  ) async {
    final client = MockClient((_) async => jsonResponse({'events': []}));

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();

    expect(find.text('Data event dari server tidak sesuai.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('halaman event tidak overflow pada ukuran layar ponsel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = MockClient(
      (_) async => jsonResponse([
        {
          'id': 22,
          'title': 'Aksi Bersih Lingkungan Bersama Komunitas Jakarta Utara',
          'description':
              'Kegiatan membersihkan area taman dan saluran air bersama warga.',
          'location_name': 'Taman Kota Jakarta Utara dekat halte utama',
          'organizer': 'komunitas-peduli-lingkungan',
          'quota': 30,
        },
      ]),
    );

    for (final size in const [
      Size(320, 640),
      Size(360, 800),
      Size(393, 852),
      Size(430, 932),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(eventsApp(client));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'Viewport $size');
      expect(
        find.text('Aksi Bersih Lingkungan Bersama Komunitas Jakarta Utara'),
        findsOneWidget,
      );
    }
  });

  testWidgets('filter laporan dapat memilih status kebersihan', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/events/reports/stats/') {
        return jsonResponse({
          'total_reports': 2,
          'uncleaned_reports': 1,
          'cleaned_reports': 1,
        });
      }
      if (request.url.path == '/api/events/reports/') {
        return jsonResponse([
          {
            'id': 1,
            'title': 'Sampah di taman',
            'category': 'plastic',
            'cleanup_status': 'reported',
          },
          {
            'id': 2,
            'title': 'Area sungai selesai dibersihkan',
            'category': 'plastic',
            'cleanup_status': 'cleaned',
          },
        ]);
      }
      return jsonResponse([]);
    });

    await tester.pumpWidget(eventsApp(client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();

    expect(find.text('Sampah di taman'), findsOneWidget);

    final statusFilter = find.byTooltip('Filter status laporan');
    await tester.ensureVisible(statusFilter);
    await tester.tap(statusFilter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sudah dibersihkan').last);
    await tester.pumpAndSettle();

    expect(find.text('Sampah di taman'), findsNothing);
    expect(find.text('Area sungai selesai dibersihkan'), findsOneWidget);
  });
}
