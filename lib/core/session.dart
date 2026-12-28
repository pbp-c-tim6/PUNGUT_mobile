import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Data singkat user yang sedang login (dari /api/auth/me/).
class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.isAdmin,
    this.profilePictureUrl,
  });

  final int id;
  final String username;
  final String displayName;
  final bool isAdmin;
  final String? profilePictureUrl;

  factory CurrentUser.fromJson(Map<String, dynamic> json) => CurrentUser(
    id: json['id'] as int,
    username: json['username'] as String,
    displayName:
        (json['display_name'] as String?) ?? userOrFallback(json['username']),
    isAdmin: (json['is_admin'] as bool?) ?? false,
    profilePictureUrl: json['profile_picture_url'] as String?,
  );

  static String userOrFallback(Object? value) => value?.toString() ?? '';

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'display_name': displayName,
    'is_admin': isAdmin,
    if (profilePictureUrl != null) 'profile_picture_url': profilePictureUrl,
  };
}

/// Status login aplikasi. Ambil dari mana saja dengan:
/// ```dart
/// final session = context.watch<Session>();   // ikut rebuild saat login/logout
/// final api = context.read<Session>().api;    // untuk memanggil API
/// ```
class Session extends ChangeNotifier {
  Session({ApiClient? api}) {
    this.api =
        api ?? ApiClient(tokenProvider: () => _token, onUnauthorized: _clear);
  }

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  late final ApiClient api;
  String? _token;
  CurrentUser? _user;

  bool get isLoggedIn => _token != null;
  CurrentUser? get user => _user;
  bool get isAdmin => _user?.isAdmin ?? false;

  /// Dipanggil sekali saat aplikasi dibuka: pakai lagi token yang tersimpan.
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    final userJson = prefs.getString(_userKey);
    if (_token != null && userJson != null) {
      _user = CurrentUser.fromJson(
        jsonDecode(userJson) as Map<String, dynamic>,
      );
    }
    notifyListeners();
    if (_token != null) refreshUser();
  }

  /// Ambil ulang data user. Kalau token sudah tidak berlaku (mis. akun di-ban),
  /// ApiClient memanggil [_clear] lewat onUnauthorized.
  Future<void> refreshUser() async {
    try {
      final data = await api.get('/api/auth/me/') as Map<String, dynamic>;
      final existingPicture = _user?.profilePictureUrl;
      final parsed = CurrentUser.fromJson(data);
      _user = CurrentUser(
        id: parsed.id,
        username: parsed.username,
        displayName: parsed.displayName,
        isAdmin: parsed.isAdmin,
        profilePictureUrl: parsed.profilePictureUrl ?? existingPicture,
      );
      await _save();
      notifyListeners();
      unawaited(_refreshProfilePicture(parsed.id));
    } on ApiException {
      // Offline: tetap pakai data tersimpan.
    }
  }

  Future<void> _refreshProfilePicture(int userId) async {
    try {
      final profile =
          await api.get('/api/accounts/profile/$userId/')
              as Map<String, dynamic>;
      final url = (profile['profile_picture_url'] as String?)?.trim();
      final user = _user;
      if (user == null || user.id != userId) return;
      final normalized = (url != null && url.isNotEmpty) ? url : null;
      if (normalized == user.profilePictureUrl) return;
      _user = CurrentUser(
        id: user.id,
        username: user.username,
        displayName: user.displayName,
        isAdmin: user.isAdmin,
        profilePictureUrl: normalized,
      );
      await _save();
      notifyListeners();
    } catch (_) {
      // Abaikan jika endpoint profil gagal atau belum tersedia.
    }
  }

  /// Memperbarui data ringkas yang ditampilkan aplikasi setelah profil berubah.
  Future<void> updateCurrentUser({
    required String displayName,
    String? profilePictureUrl,
  }) async {
    final user = _user;
    if (user == null) return;
    _user = CurrentUser(
      id: user.id,
      username: user.username,
      displayName: displayName,
      isAdmin: user.isAdmin,
      profilePictureUrl: profilePictureUrl ?? user.profilePictureUrl,
    );
    await _save();
    notifyListeners();
  }

  /// Melempar [ApiException] kalau username/password salah.
  Future<void> login(String username, String password) async {
    final data = await api.post(
      '/api/auth/token/',
      body: {'username': username, 'password': password},
    ) as Map<String, dynamic>;
    _token = data['token'] as String;
    _user = CurrentUser.fromJson(data['user'] as Map<String, dynamic>);
    await _save();
    notifyListeners();
    unawaited(_refreshProfilePicture(_user!.id));
  }

  /// Membuat akun baru, lalu langsung masuk ke aplikasi.
  Future<void> register({
    required String username,
    required String password,
    required String passwordConfirmation,
    String? displayName,
  }) async {
    final data = await api.post(
      '/api/accounts/register/',
      body: {
        'username': username,
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
      },
    ) as Map<String, dynamic>;

    if (data['token'] is String && data['user'] is Map) {
      _token = data['token'] as String;
      _user = CurrentUser.fromJson(
        Map<String, dynamic>.from(data['user'] as Map),
      );
      await _save();
      notifyListeners();
    } else {
      await login(username, password);
    }
  }

  Future<void> logout() async {
    try {
      await api.post('/api/auth/logout/');
    } on ApiException {
      // Tetap logout di aplikasi walau server tidak bisa dihubungi.
    }
    await _clear();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, _token!);
    await prefs.setString(_userKey, jsonEncode(_user!.toJson()));
  }

  Future<void> _clear() async {
    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    notifyListeners();
  }
}
