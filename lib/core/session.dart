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
  });

  final int id;
  final String username;
  final String displayName;
  final bool isAdmin;

  factory CurrentUser.fromJson(Map<String, dynamic> json) => CurrentUser(
    id: json['id'] as int,
    username: json['username'] as String,
    displayName:
        (json['display_name'] as String?) ?? json['username'] as String,
    isAdmin: (json['is_admin'] as bool?) ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'display_name': displayName,
    'is_admin': isAdmin,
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
      _user = CurrentUser.fromJson(data);
      await _save();
      notifyListeners();
    } on ApiException {
      // Offline: tetap pakai data tersimpan.
    }
  }

  /// Memperbarui data ringkas yang ditampilkan aplikasi setelah profil berubah.
  Future<void> updateCurrentUser({required String displayName}) async {
    final user = _user;
    if (user == null) return;
    _user = CurrentUser(
      id: user.id,
      username: user.username,
      displayName: displayName,
      isAdmin: user.isAdmin,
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
