import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/core/theme.dart';
import 'package:pungut/modules/events/location_picker_page.dart';
import 'package:pungut/modules/maps/maps_page.dart';
import 'package:pungut/modules/maps/models.dart';
import 'package:pungut/modules/maps/widgets/add_location_dialog.dart';
import 'package:pungut/modules/maps/widgets/point_detail_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

Widget _wrap(Widget child, http.Client client) {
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

  group('MapPoint Model Tests', () {
    test('fromLocationJson parses location data correctly', () {
      final pt = MapPoint.fromLocationJson({
        'id': 1,
        'name': 'Taman Monas',
        'description': 'Area hijau pusat kota',
        'latitude': -6.175392,
        'longitude': 106.827153,
        'created_at': '2026-11-20T10:00:00Z',
      });

      expect(pt.id, 1);
      expect(pt.type, MapPointType.location);
      expect(pt.title, 'Taman Monas');
      expect(pt.latitude, closeTo(-6.175392, 0.0001));
      expect(pt.longitude, closeTo(106.827153, 0.0001));
      expect(pt.markerIcon, Icons.location_on_rounded);
    });

    test('fromEventJson parses event data with green marker', () {
      final pt = MapPoint.fromEventJson({
        'id': 10,
        'title': 'Bersih Pantai Ancol',
        'description': 'Aksi bersih pantai bersama',
        'latitude': '-6.12',
        'longitude': '106.83',
        'category': 'beach',
        'category_display': 'Pantai',
        'quota': 25,
      });

      expect(pt.type, MapPointType.event);
      expect(pt.markerColor, PungutColors.green);
      expect(pt.effectiveCategory, 'Pantai');
      expect(pt.quota, 25);
    });

    test('fromReportJson distinguishes cleaned vs uncleaned reports', () {
      final dirty = MapPoint.fromReportJson({
        'id': 2,
        'location_name': 'Kali Ciliwung',
        'description': 'Banyak sampah plastik',
        'latitude': -6.20,
        'longitude': 106.84,
        'cleanup_status': 'reported',
        'urgency': 'high',
      });

      final clean = MapPoint.fromReportJson({
        'id': 3,
        'location_name': 'Taman Menteng',
        'description': 'Sudah dibersihkan',
        'latitude': -6.19,
        'longitude': 106.83,
        'cleanup_status': 'cleaned',
      });

      expect(dirty.isCleaned, isFalse);
      expect(dirty.markerColor, PungutColors.orange);
      expect(clean.isCleaned, isTrue);
      expect(clean.markerColor, const Color(0xFF0284C7));
    });
  });

  group('MapsPage Widget Tests', () {
    testWidgets('menampilkan Impact Bar dan data dari API', (tester) async {
      final client = MockClient((req) async {
        if (req.url.path == '/api/maps/locations/') {
          return _jsonResponse([
            {
              'id': 1,
              'name': 'Monas',
              'description': 'Pusat Jakarta',
              'latitude': -6.175392,
              'longitude': 106.827153,
            },
          ]);
        }
        if (req.url.path == '/api/events/') {
          return _jsonResponse([
            {
              'id': 5,
              'title': 'Pantai Ancol Bersih',
              'description': 'Cleanup rutin',
              'latitude': -6.12,
              'longitude': 106.83,
              'category': 'beach',
              'category_display': 'Pantai',
            },
          ]);
        }
        if (req.url.path == '/api/events/reports/') {
          return _jsonResponse([
            {
              'id': 8,
              'location_name': 'Selokan Tebet',
              'description': 'Sampah plastik',
              'latitude': -6.23,
              'longitude': 106.85,
              'cleanup_status': 'cleaned',
            },
          ]);
        }
        return _jsonResponse([], 404);
      });

      await tester.pumpWidget(_wrap(const MapsPage(), client));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Event: '), findsOneWidget);
      expect(find.text('Laporan: '), findsOneWidget);
      expect(find.text('Bersih: '), findsOneWidget);
      expect(find.text('Tersimpan: '), findsOneWidget);
      expect(find.text('Tambah Lokasi'), findsOneWidget);
      expect(find.text('Belum Ada Titik Lokasi'), findsNothing);

      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final tileLayer = map.children.whereType<TileLayer>().single;
      expect(
        tileLayer.tileProvider.headers['User-Agent'],
        'flutter_map (com.pungut.pungut)',
      );
      expect(
        map.children.whereType<MarkerLayer>().single.markers,
        hasLength(3),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Event Clean-Up'));
      await tester.pump();
      final filteredMap = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(
        filteredMap.children.whereType<MarkerLayer>().single.markers,
        hasLength(1),
      );

      await tester.tap(find.byTooltip('Ganti Tampilan Peta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pilih Tampilan Peta'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Esri Street Map (Modern)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final updatedMap = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(
        updatedMap.children.whereType<TileLayer>().single.urlTemplate,
        MapTileLayerStyle.esriStreets.urlTemplate,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('mode pemilihan mengembalikan koordinat marker API', (
      tester,
    ) async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/maps/locations/') {
          return _jsonResponse([
            {
              'id': 1,
              'name': 'Taman Monas',
              'description': 'Area hijau pusat kota',
              'latitude': -6.175392,
              'longitude': 106.827153,
            },
          ]);
        }
        return _jsonResponse([]);
      });
      MapLocationSelection? selection;

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          MapsPage(onLocationSelected: (point) => selection = point),
          client,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Pilih lokasi'), findsOneWidget);
      expect(find.text('Tambah Lokasi'), findsNothing);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.location_on_rounded));
      await tester.pump();

      expect(selection?.latitude, -6.175392);
      expect(selection?.longitude, 106.827153);
      expect(selection?.name, 'Taman Monas');
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'menampilkan pesan Belum Ada Titik Lokasi saat database kosong',
      (tester) async {
        final client = MockClient((req) async {
          return _jsonResponse([]);
        });

        await tester.pumpWidget(_wrap(const MapsPage(), client));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Belum Ada Titik Lokasi'), findsOneWidget);
        expect(find.text('Tambah Lokasi Pertama'), findsOneWidget);
      },
    );

    testWidgets('menampilkan pesan filter kosong saat pencarian tidak cocok', (
      tester,
    ) async {
      final client = MockClient((req) async {
        if (req.url.path == '/api/maps/locations/') {
          return _jsonResponse([
            {
              'id': 1,
              'name': 'Monas',
              'description': 'Jakarta Pusat',
              'latitude': -6.175392,
              'longitude': 106.827153,
            },
          ]);
        }
        return _jsonResponse([]);
      });

      await tester.pumpWidget(_wrap(const MapsPage(), client));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.enterText(find.byType(TextField), 'lokasi_tidak_ada_xyz');
      await tester.pump();

      expect(find.text('Tidak Ada Titik yang Sesuai'), findsOneWidget);
      expect(find.text('Reset Filter'), findsOneWidget);
    });
  });

  testWidgets('pemilih lokasi memakai headers tile mutable di Android', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildPungutTheme(), home: const LocationPickerPage()),
    );
    await tester.pump();

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    final tileLayer = map.children.whereType<TileLayer>().single;
    expect(tileLayer.tileProvider.headers['User-Agent'], 'PUNGUT Mobile/1.0');
    expect(tester.takeException(), isNull);
  });

  group('PointDetailSheet & AddLocationDialog Tests', () {
    testWidgets('PointDetailSheet memuat aktivitas event & estimasi poin', (
      tester,
    ) async {
      final client = MockClient((req) async {
        if (req.url.path == '/maps/events/10/activities/') {
          return _jsonResponse({
            'event_id': 10,
            'activity_count': 1,
            'activities': [
              {
                'id': 1,
                'user': 'adinda',
                'title': 'Pungut sampah plastik',
                'duration_minutes': 45,
                'description': 'Bersih-bersih area barat',
                'date': '09 Dec 2026',
                'verification_status': 'Terverifikasi',
              },
            ],
          });
        }
        return _jsonResponse({}, 404);
      });

      const eventPoint = MapPoint(
        id: 10,
        type: MapPointType.event,
        title: 'Bersih Pantai Ancol',
        description: 'Aksi bersih bersama',
        latitude: -6.12,
        longitude: 106.83,
        category: 'beach',
        categoryDisplay: 'Pantai',
        quota: 20,
      );

      await tester.pumpWidget(
        _wrap(
          const Scaffold(body: PointDetailSheet(point: eventPoint)),
          client,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bersih Pantai Ancol'), findsOneWidget);
      expect(find.text('+50 pts'), findsOneWidget);
      expect(find.text('+30 pts'), findsOneWidget);
      expect(find.text('adinda'), findsOneWidget);
      expect(find.text('Pungut sampah plastik'), findsOneWidget);
    });

    testWidgets('AddLocationDialog mengirim POST /api/maps/locations/', (
      tester,
    ) async {
      Map<String, dynamic>? postedBody;
      final client = MockClient((req) async {
        if (req.method == 'POST' && req.url.path == '/api/maps/locations/') {
          postedBody = jsonDecode(req.body) as Map<String, dynamic>;
          return _jsonResponse({
            'id': 99,
            ...postedBody!,
            'created_at': '2026-12-09T12:00:00Z',
          }, 201);
        }
        return _jsonResponse({}, 404);
      });

      await tester.pumpWidget(
        _wrap(
          const Scaffold(
            body: AddLocationDialog(
              initialName: 'Taman Suropati',
              initialLatitude: -6.1994,
              initialLongitude: 106.8326,
            ),
          ),
          client,
        ),
      );

      await tester.tap(find.text('Simpan Lokasi'));
      await tester.pumpAndSettle();

      expect(postedBody, isNotNull);
      expect(postedBody!['name'], 'Taman Suropati');
      expect(postedBody!['latitude'], closeTo(-6.1994, 0.0001));
      expect(postedBody!['longitude'], closeTo(106.8326, 0.0001));
    });
  });
}
