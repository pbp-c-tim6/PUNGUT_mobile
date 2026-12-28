import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/api_client.dart';

/// Client for the endpoints defined by Django's accounts API.
///
/// The service shares the app-wide [ApiClient], so auth headers and API errors
/// are handled consistently with the rest of the app.
class AccountsService {
  AccountsService(this._api);

  static const _basePath = '/api/accounts/';

  final ApiClient _api;

  /// Registers a user and returns the serialized public profile.
  Future<Map<String, dynamic>> register({
    required String username,
    required String password,
    String? email,
    String? firstName,
    String? lastName,
    String? displayName,
    String? bio,
  }) async {
    final response = await _api.post(
      '${_basePath}register/',
      body: {
        'username': username,
        'password': password,
        if (email != null && email.isNotEmpty) 'email': email,
        if (firstName != null && firstName.isNotEmpty) 'first_name': firstName,
        if (lastName != null && lastName.isNotEmpty) 'last_name': lastName,
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
        if (bio != null && bio.isNotEmpty) 'bio': bio,
      },
    );
    return _asMap(response, 'register');
  }

  /// Lists public profiles. When provided, [query] filters by name or username.
  Future<List<Map<String, dynamic>>> listProfiles({String? query}) async {
    final response = await _api.get(
      '${_basePath}profile/',
      query: {'q': query},
    );
    if (response is! List) {
      throw const FormatException('Expected a list of account profiles.');
    }

    return [
      for (final profile in response) _asMap(profile, 'profile list item'),
    ];
  }

  /// Loads a profile by user ID.
  Future<Map<String, dynamic>> getProfile(int userId) async {
    final response = await _api.get(_profilePath(userId));
    return _asMap(response, 'profile');
  }

  /// Loads the public profile summary and follow state for [userId].
  Future<Map<String, dynamic>> getProfilePreview(int userId) async {
    final response = await _api.get('${_profilePath(userId)}preview/');
    return _asMap(response, 'profile preview');
  }

  Future<List<Map<String, dynamic>>> getFollowers(int userId) async =>
      _asList(await _api.get('${_profilePath(userId)}followers/'), 'followers');

  Future<List<Map<String, dynamic>>> getUserActivities(int userId) async =>
      _asList(
        await _api.get('/api/activity/users/$userId/'),
        'user activities',
      );

  Future<List<Map<String, dynamic>>> getUserEvents(int userId) async =>
      _asList(await _api.get('/api/events/users/$userId/'), 'user events');

  Future<Map<String, dynamic>> getUserBadges(int userId) async => _asMap(
    await _api.get('/api/gamification/users/$userId/badges/'),
    'user badges',
  );

  /// Partially updates the signed-in user's profile.
  Future<Map<String, dynamic>> updateProfile(
    int userId, {
    required Map<String, Object?> fields,
    Uint8List? profilePictureBytes,
    String? profilePictureFilename,
    Uint8List? bannerBytes,
    String? bannerFilename,
  }) async {
    final path = _profilePath(userId);
    final files = <http.MultipartFile>[];
    if (profilePictureBytes != null) {
      if (profilePictureFilename == null || profilePictureFilename.isEmpty) {
        throw ArgumentError.value(
          profilePictureFilename,
          'profilePictureFilename',
          'A filename is required when uploading a profile picture.',
        );
      }
      files.add(
        http.MultipartFile.fromBytes(
          'profile_picture',
          profilePictureBytes,
          filename: profilePictureFilename,
        ),
      );
    }
    if (bannerBytes != null) {
      if (bannerFilename == null || bannerFilename.isEmpty) {
        throw ArgumentError.value(
          bannerFilename,
          'bannerFilename',
          'A filename is required when uploading a banner.',
        );
      }
      files.add(
        http.MultipartFile.fromBytes(
          'banner',
          bannerBytes,
          filename: bannerFilename,
        ),
      );
    }

    final Object? response;
    if (files.isEmpty) {
      response = await _api.patch(path, body: fields);
    } else {
      response = await _api.multipart(
        path,
        method: 'PATCH',
        fields: {
          for (final entry in fields.entries)
            if (entry.value != null) entry.key: entry.value.toString(),
        },
        files: files,
      );
    }
    return _asMap(response, 'updated profile');
  }

  /// Replaces the signed-in user's profile.
  Future<Map<String, dynamic>> replaceProfile(
    int userId, {
    required Map<String, Object?> fields,
  }) async {
    final response = await _api.put(_profilePath(userId), body: fields);
    return _asMap(response, 'updated profile');
  }

  /// Toggles the signed-in user's follow state for [userId].
  Future<FollowResult> toggleFollow(int userId) async {
    final response = _asMap(
      await _api.post('${_profilePath(userId)}follow/'),
      'follow result',
    );
    return FollowResult.fromJson(response);
  }

  /// Retrieves the signed-in user's settings.
  Future<Map<String, dynamic>> getSettings() async {
    final response = await _api.get('${_basePath}settings/');
    return _asMap(response, 'account settings');
  }

  /// Partially updates the signed-in user's settings.
  Future<Map<String, dynamic>> updateSettings({
    required Map<String, Object?> fields,
  }) async {
    final response = await _api.patch('${_basePath}settings/', body: fields);
    return _asMap(response, 'updated account settings');
  }

  /// Replaces the signed-in user's settings.
  Future<Map<String, dynamic>> replaceSettings({
    required Map<String, Object?> fields,
  }) async {
    final response = await _api.put('${_basePath}settings/', body: fields);
    return _asMap(response, 'updated account settings');
  }

  /// Changes the signed-in user's password.
  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await _api.post(
      '${_basePath}settings/password/',
      body: {'old_password': oldPassword, 'new_password': newPassword},
    );
    return _asMap(response, 'password change result');
  }

  String _profilePath(int userId) => '${_basePath}profile/$userId/';

  Map<String, dynamic> _asMap(Object? value, String responseName) {
    if (value is! Map) {
      throw FormatException('Expected a JSON object for $responseName.');
    }
    return Map<String, dynamic>.from(value);
  }

  List<Map<String, dynamic>> _asList(Object? value, String responseName) {
    final Object? rows;
    if (value is List) {
      rows = value;
    } else if (value is Map && value['results'] is List) {
      rows = value['results'];
    } else {
      throw FormatException('Expected a JSON list for $responseName.');
    }
    return [for (final row in rows as List) _asMap(row, '$responseName item')];
  }
}

class FollowResult {
  const FollowResult({required this.isFollowing, required this.followerCount});

  final bool isFollowing;
  final int followerCount;

  factory FollowResult.fromJson(Map<String, dynamic> json) => FollowResult(
    isFollowing: json['is_following'] as bool,
    followerCount: json['follower_count'] as int,
  );
}
