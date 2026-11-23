import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pungut/core/api_client.dart';

ApiClient clientFor(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(tokenProvider: () => null, client: MockClient(handler));

void main() {
  test('jawaban 200 yang bukan JSON menjadi ApiException', () async {
    final api = clientFor((_) async => http.Response('<html>maintenance</html>', 200));
    await expectLater(api.get('/api/'), throwsA(isA<ApiException>()));
  });

  test('jawaban 204 kosong tetap berhasil', () async {
    final api = clientFor((_) async => http.Response('', 204));
    expect(await api.post('/api/auth/logout/'), isNull);
  });

  testWidgets('server yang tidak menjawab berakhir dengan ApiException', (tester) async {
    final api = clientFor((_) => Completer<http.Response>().future);
    Object? error;
    unawaited(api.get('/api/').catchError((Object e) => error = e));

    await tester.pump(const Duration(seconds: 21));
    expect(error, isA<ApiException>());
  });
}
