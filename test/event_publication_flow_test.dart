import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/core/session.dart';
import 'package:pungut/core/theme.dart';
import 'package:pungut/modules/events/event_detail_page.dart';
import 'package:pungut/modules/events/event_form_page.dart';
import 'package:pungut/modules/events/events_page.dart';
import 'package:pungut/modules/events/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

class _RecordingClient extends http.BaseClient {
  _RecordingClient(this.onRequest);

  final Future<http.Response> Function(http.BaseRequest request) onRequest;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await onRequest(request);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      request: request,
      headers: response.headers,
      contentLength: response.contentLength,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}

Widget eventTestApp({required Session session, required Widget home}) =>
    ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(theme: buildPungutTheme(), home: home),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('draf baru dapat disimpan tanpa jadwal, lokasi, dan deskripsi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    http.MultipartRequest? submittedRequest;
    final client = _RecordingClient((request) async {
      submittedRequest = request as http.MultipartRequest;
      return jsonResponse({});
    });
    final session = Session(
      api: ApiClient(tokenProvider: () => 'test-token', client: client),
    );

    await tester.pumpWidget(
      eventTestApp(session: session, home: const EventFormPage()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Rencana bersih');
    final draftSwitch = find.byKey(const ValueKey('event-draft-switch'));
    await tester.ensureVisible(draftSwitch);
    await tester.tap(draftSwitch);
    await tester.pumpAndSettle();
    final saveButton = find.byKey(const ValueKey('event-save-button'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(submittedRequest?.method, 'POST');
    expect(submittedRequest?.url.path, '/api/events/');
    expect(submittedRequest?.fields['status'], 'draft');
    expect(submittedRequest?.fields['title'], 'Rencana bersih');
    expect(submittedRequest?.fields.containsKey('event_date'), isFalse);
    expect(submittedRequest?.fields['location_name'], isEmpty);
    expect(submittedRequest?.fields['description'], isEmpty);
    expect(find.text('Draf event tersimpan'), findsOneWidget);
  });

  testWidgets('pemilik dapat memublikasikan draf lewat form edit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    http.MultipartRequest? submittedRequest;
    final client = _RecordingClient((request) async {
      submittedRequest = request as http.MultipartRequest;
      return jsonResponse({});
    });
    final session = Session(
      api: ApiClient(tokenProvider: () => 'test-token', client: client),
    );
    final draft = CleanupEvent(
      id: 7,
      title: 'Rencana bersih',
      description: 'Kumpul bersama relawan.',
      locationName: 'Taman kota',
      eventDate: DateTime.now().add(const Duration(days: 3)),
      quota: 10,
      status: 'draft',
      isOwner: true,
    );

    await tester.pumpWidget(
      eventTestApp(
        session: session,
        home: EventFormPage(event: draft),
      ),
    );
    await tester.pumpAndSettle();
    final draftSwitch = find.byKey(const ValueKey('event-draft-switch'));
    await tester.ensureVisible(draftSwitch);
    await tester.tap(draftSwitch);
    await tester.pumpAndSettle();
    final saveButton = find.byKey(const ValueKey('event-save-button'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(submittedRequest?.method, 'PATCH');
    expect(submittedRequest?.url.path, '/api/events/7/');
    expect(submittedRequest?.fields['status'], 'published');
    expect(submittedRequest?.fields['event_date'], isNotEmpty);
    expect(find.text('Event berhasil dipublikasikan'), findsOneWidget);
  });

  testWidgets('Event Saya memisahkan draf, terbit, dan arsip', (tester) async {
    tester.view.physicalSize = const Size(393, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = MockClient((request) async {
      if (request.url.path == '/api/auth/token/') {
        return jsonResponse({
          'token': 'test-token',
          'user': {
            'id': 1,
            'username': 'michelle',
            'display_name': 'Michelle',
            'is_admin': false,
          },
        });
      }
      if (request.url.path == '/api/events/mine/') {
        return jsonResponse([
          {
            'id': 41,
            'title': 'Draf sebelum jadwal',
            'status': 'draft',
            'is_archived': false,
            'lifecycle_status': 'not_started',
          },
          {
            'id': 42,
            'title': 'Draf dalam arsip',
            'status': 'draft',
            'is_archived': true,
            'lifecycle_status': 'not_started',
          },
          {
            'id': 43,
            'title': 'Event terbit',
            'status': 'published',
            'is_archived': false,
            'lifecycle_status': 'not_started',
          },
        ]);
      }
      return jsonResponse([]);
    });
    final session = Session(
      api: ApiClient(tokenProvider: () => 'test-token', client: client),
    );
    await session.login('michelle', 'not-used-by-mock');

    await tester.pumpWidget(
      eventTestApp(
        session: session,
        home: const Scaffold(body: EventsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Event saya'));
    await tester.pumpAndSettle();

    expect(find.text('Draf sebelum jadwal'), findsOneWidget);
    expect(find.text('Draf dalam arsip'), findsOneWidget);
    expect(find.text('Event terbit'), findsOneWidget);
    expect(find.text('Diarsipkan'), findsOneWidget);
    // The archived draft is labelled only as archived, never as a current draft.
    expect(find.text('Draf'), findsNWidgets(2));

    final statusFilter = find.byKey(
      const ValueKey('my-event-publication-filter'),
    );
    await tester.tap(
      find.descendant(of: statusFilter, matching: find.text('Draf')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Draf sebelum jadwal'), findsOneWidget);
    expect(find.text('Draf dalam arsip'), findsNothing);
    expect(find.text('Event terbit'), findsNothing);

    await tester.tap(
      find.descendant(of: statusFilter, matching: find.text('Arsip')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Draf dalam arsip'), findsOneWidget);
    expect(find.text('Draf sebelum jadwal'), findsNothing);
    expect(find.text('Event terbit'), findsNothing);
    expect(find.text('Diarsipkan'), findsOneWidget);
    expect(find.text('Draf'), findsOneWidget);
  });

  testWidgets('detail arsip tidak menampilkan aksi atau badge draf', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/events/42/');
      return jsonResponse({
        'id': 42,
        'title': 'Draf dalam arsip',
        'status': 'draft',
        'is_archived': true,
        'lifecycle_status': 'not_started',
        'is_owner': true,
      });
    });
    final session = Session(
      api: ApiClient(tokenProvider: () => null, client: client),
    );

    await tester.pumpWidget(
      eventTestApp(session: session, home: const EventDetailPage(eventId: 42)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Diarsipkan'), findsOneWidget);
    expect(find.text('Draf'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Event sudah diarsipkan.'), findsOneWidget);
    expect(find.text('Edit draf'), findsNothing);
    expect(find.text('Arsipkan draf'), findsNothing);
    expect(find.text('Gabung event'), findsNothing);
  });
}
