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
    required String passwordConfirmation,
    String? displayName,
  }) async {
    final response = await _api.post(
      '${_basePath}register/',
      body: {
        'username': username,
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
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

  /// Partially updates the signed-in user's profile.
  Future<Map<String, dynamic>> updateProfile(
    int userId, {
    required Map<String, Object?> fields,
  }) async {
    final response = await _api.patch(_profilePath(userId), body: fields);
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
  ///
  /// Field names are delegated to the Django serializer as they are not
  /// specified in the accounts API view contract.
  Future<Map<String, dynamic>> changePassword({
    required Map<String, Object?> fields,
  }) async {
    final response = await _api.post(
      '${_basePath}settings/password/',
      body: fields,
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
