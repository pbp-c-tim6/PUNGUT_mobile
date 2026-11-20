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

http.Response jsonResponse(Object body, [int status = 200]) => http.Response.bytes(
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
  final session = Session(api: ApiClient(tokenProvider: () => 'token_dummy', client: client));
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

  testWidgets('FeedPage menampilkan status kosong saat tidak ada aktivitas', (tester) async {
    final client = MockClient((req) async {
      return jsonResponse([]);
    });

    await tester.pumpWidget(wrap(const FeedPage(), client));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada aktivitas'), findsOneWidget);
    expect(find.textContaining('Jadilah relawan pertama'), findsOneWidget);
  });

  testWidgets('FeedPage menampilkan pesan error dan tombol coba lagi', (tester) async {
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
}
