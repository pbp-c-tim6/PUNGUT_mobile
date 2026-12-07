import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pungut/core/api_client.dart';
import 'package:pungut/modules/accounts/services/accounts_service.dart';

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

void main() {
  test(
    'accounts service calls profile, follow, settings, and password APIs',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/follow/')) {
          return jsonResponse({'is_following': true, 'follower_count': 4});
        }
        if (request.url.path.endsWith('/settings/password/')) {
          return jsonResponse({'detail': 'Password changed successfully.'});
        }
        if (request.method == 'GET' && request.url.path.endsWith('/profile/')) {
          return jsonResponse([
            {'id': 7, 'username': 'ana'},
          ]);
        }
        if (request.method == 'GET' &&
            request.url.path.endsWith('/settings/')) {
          return jsonResponse({'activity_visible': true});
        }
        if (request.url.path.endsWith('/profile/7/')) {
          return jsonResponse({'id': 7, 'username': 'ana'});
        }
        if (request.url.path.endsWith('/settings/')) {
          return jsonResponse({'activity_visible': false});
        }
        if (request.url.path.endsWith('/register/')) {
          return jsonResponse({'id': 8, 'username': 'budi'}, 201);
        }
        return jsonResponse({'detail': 'Not found.'}, 404);
      });
      final service = AccountsService(
        ApiClient(tokenProvider: () => 'test-token', client: client),
      );

      final registered = await service.register(
        username: 'budi',
        password: 'password',
        passwordConfirmation: 'password',
        displayName: 'Budi',
      );
      expect(registered['username'], 'budi');
      expect(jsonDecode(requests.first.body), {
        'username': 'budi',
        'password': 'password',
        'password_confirmation': 'password',
        'display_name': 'Budi',
      });

      final profiles = await service.listProfiles(query: 'ana');
      expect(profiles.single['username'], 'ana');
      expect(requests.last.url.queryParameters['q'], 'ana');

      final profile = await service.getProfile(7);
      expect(profile['id'], 7);
      await service.updateProfile(7, fields: {'bio': 'Cleaner'});
      await service.replaceProfile(7, fields: {'display_name': 'Ana P.'});
      expect(await service.toggleFollow(7), isA<FollowResult>());
      expect((await service.toggleFollow(7)).followerCount, 4);

      expect((await service.getSettings())['activity_visible'], isTrue);
      expect(
        (await service.updateSettings(
          fields: {'activity_visible': false},
        ))['activity_visible'],
        isFalse,
      );
      await service.replaceSettings(fields: {'activity_visible': true});
      expect(
        (await service.changePassword(
          fields: {'old_password': 'old', 'new_password': 'new'},
        ))['detail'],
        'Password changed successfully.',
      );

      expect(
        requests.every((request) {
          return request.headers['authorization'] == 'Token test-token';
        }),
        isTrue,
      );
      expect(requests.map((request) => request.method), [
        'POST',
        'GET',
        'GET',
        'PATCH',
        'PUT',
        'POST',
        'POST',
        'GET',
        'PATCH',
        'PUT',
        'POST',
      ]);
      expect(requests.map((request) => request.url.path), [
        '/api/accounts/register/',
        '/api/accounts/profile/',
        '/api/accounts/profile/7/',
        '/api/accounts/profile/7/',
        '/api/accounts/profile/7/',
        '/api/accounts/profile/7/follow/',
        '/api/accounts/profile/7/follow/',
        '/api/accounts/settings/',
        '/api/accounts/settings/',
        '/api/accounts/settings/',
        '/api/accounts/settings/password/',
      ]);
    },
  );
}
