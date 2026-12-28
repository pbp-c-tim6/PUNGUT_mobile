import 'dart:typed_data';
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
        if (request.url.path.endsWith('/profile/7/followers/')) {
          return jsonResponse([
            {'id': 9, 'username': 'ana'},
          ]);
        }
        if (request.url.path == '/api/accounts/profile/7/preview/') {
          return jsonResponse({
            'id': 7,
            'username': 'ana',
            'display_name': 'Ana',
            'is_private': true,
            'is_following': false,
            'is_follow_request_pending': true,
          });
        }
        if (request.url.path == '/api/activity/users/7/' ||
            request.url.path == '/api/events/users/7/') {
          return jsonResponse([
            {'id': 1},
          ]);
        }
        if (request.url.path == '/api/gamification/users/7/badges/') {
          return jsonResponse({'earned_count': 1});
        }
        if (request.url.path.endsWith('/profile/7/') &&
            request.method == 'PATCH' &&
            request.headers['content-type']?.startsWith(
                  'multipart/form-data',
                ) ==
                true) {
          return jsonResponse({
            'id': 7,
            'username': 'ana',
            'profile_picture_url': 'https://example.com/profile.png',
          });
        }
        if (request.method == 'GET' && request.url.path.endsWith('/profile/')) {
          return jsonResponse([
            {'id': 7, 'username': 'ana'},
          ]);
        }
        if (request.method == 'GET' &&
            request.url.path.endsWith('/settings/')) {
          return jsonResponse({
            'is_private': false,
            'notify_event_activity': true,
          });
        }
        if (request.url.path.endsWith('/profile/7/')) {
          return jsonResponse({'id': 7, 'username': 'ana'});
        }
        if (request.url.path.endsWith('/settings/')) {
          return jsonResponse({
            'is_private': true,
            'notify_event_activity': false,
          });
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
        email: 'budi@example.com',
        firstName: 'Budi',
        lastName: 'Santoso',
        displayName: 'Budi',
        bio: 'Suka bersih-bersih.',
      );
      expect(registered['username'], 'budi');
      expect(jsonDecode(requests.first.body), {
        'username': 'budi',
        'password': 'password',
        'email': 'budi@example.com',
        'first_name': 'Budi',
        'last_name': 'Santoso',
        'display_name': 'Budi',
        'bio': 'Suka bersih-bersih.',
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

      expect((await service.getSettings())['is_private'], isFalse);
      expect(
        (await service.updateSettings(
          fields: {'is_private': true},
        ))['is_private'],
        isTrue,
      );
      expect(jsonDecode(requests[8].body), {'is_private': true});
      await service.replaceSettings(
        fields: {'is_private': false, 'notify_event_activity': true},
      );
      expect(jsonDecode(requests[9].body), {
        'is_private': false,
        'notify_event_activity': true,
      });
      expect(
        (await service.changePassword(
          oldPassword: 'old',
          newPassword: 'new',
        ))['detail'],
        'Password changed successfully.',
      );
      expect(jsonDecode(requests.last.body), {
        'old_password': 'old',
        'new_password': 'new',
      });
      final uploadedProfile = await service.updateProfile(
        7,
        fields: {'bio': 'Cleaner'},
        profilePictureBytes: Uint8List.fromList([1, 2, 3]),
        profilePictureFilename: 'profile.png',
      );
      expect(
        uploadedProfile['profile_picture_url'],
        'https://example.com/profile.png',
      );
      expect(requests.last.method, 'PATCH');
      expect(
        requests.last.headers['content-type'],
        startsWith('multipart/form-data;'),
      );
      expect(requests.last.body, contains('name="profile_picture"'));
      expect(requests.last.body, contains('filename="profile.png"'));
      expect((await service.getFollowers(7)).single['username'], 'ana');
      expect((await service.getUserActivities(7)).single['id'], 1);
      expect((await service.getUserEvents(7)).single['id'], 1);
      expect((await service.getUserBadges(7))['earned_count'], 1);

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
        'PATCH',
        'GET',
        'GET',
        'GET',
        'GET',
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
        '/api/accounts/profile/7/',
        '/api/accounts/profile/7/followers/',
        '/api/activity/users/7/',
        '/api/events/users/7/',
        '/api/gamification/users/7/badges/',
      ]);
      final preview = await service.getProfilePreview(7);
      expect(preview['is_follow_request_pending'], isTrue);
      expect(requests.last.url.path, '/api/accounts/profile/7/preview/');
    },
  );
}
