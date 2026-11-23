import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// Error dari server atau jaringan, dengan pesan yang siap ditampilkan.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.body});

  final String message;
  final int? statusCode;

  /// Isi JSON error dari DRF, mis. {"title": ["Wajib diisi."]}.
  final Object? body;

  /// Pesan error untuk satu field form, kalau ada.
  String? fieldError(String field) {
    final data = body;
    if (data is Map && data[field] is List && (data[field] as List).isNotEmpty) {
      return (data[field] as List).first.toString();
    }
    return null;
  }

  @override
  String toString() => message;
}

/// Pembungkus HTTP untuk semua modul.
///
/// Semua path relatif ke [AppConfig.baseUrl], contoh: `api.get('/api/events/')`.
/// Token login otomatis dikirim sebagai header `Authorization: Token <token>`.
/// Hasilnya sudah berupa JSON hasil decode (Map / List), atau null untuk 204.
class ApiClient {
  ApiClient({required this.tokenProvider, this.onUnauthorized, http.Client? client})
      : _client = client ?? http.Client();

  final String? Function() tokenProvider;
  final void Function()? onUnauthorized;
  final http.Client _client;

  static const _timeout = Duration(seconds: 20);
  static const _uploadTimeout = Duration(seconds: 60);

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final uri = Uri.parse(AppConfig.absoluteUrl(path));
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: {
      ...uri.queryParameters,
      for (final e in query.entries)
        if (e.value != null) e.key: e.value.toString(),
    });
  }

  Map<String, String> _headers({bool json = true}) {
    final token = tokenProvider();
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Token $token',
    };
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _client.get(_uri(path, query), headers: _headers()));

  Future<dynamic> post(String path, {Object? body}) => _send(() => _client.post(
      _uri(path), headers: _headers(), body: body == null ? null : jsonEncode(body)));

  Future<dynamic> patch(String path, {Object? body}) => _send(() => _client.patch(
      _uri(path), headers: _headers(), body: body == null ? null : jsonEncode(body)));

  Future<dynamic> put(String path, {Object? body}) => _send(() => _client.put(
      _uri(path), headers: _headers(), body: body == null ? null : jsonEncode(body)));

  Future<dynamic> delete(String path) =>
      _send(() => _client.delete(_uri(path), headers: _headers()));

  /// Kirim form dengan file (foto). Buat file pakai
  /// `http.MultipartFile.fromBytes('photo', bytes, filename: 'foto.jpg')`.
  Future<dynamic> multipart(
    String path, {
    String method = 'POST',
    Map<String, String> fields = const {},
    List<http.MultipartFile> files = const [],
  }) {
    return _send(() async {
      final request = http.MultipartRequest(method, _uri(path))
        ..headers.addAll(_headers(json: false))
        ..fields.addAll(fields)
        ..files.addAll(files);
      return http.Response.fromStream(await _client.send(request));
    }, timeout: _uploadTimeout);
  }

  Future<dynamic> _send(
    Future<http.Response> Function() request, {
    Duration timeout = _timeout,
  }) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } catch (_) {
      throw ApiException('Tidak bisa terhubung ke server. Cek koneksi internet.');
    }

    // DRF tidak menyertakan charset, jadi decode manual sebagai UTF-8.
    Object? data;
    var readable = true;
    try {
      final text = utf8.decode(response.bodyBytes);
      if (text.isNotEmpty) data = jsonDecode(text);
    } on FormatException {
      readable = false;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (readable) return data;
      throw ApiException(
        'Jawaban server tidak bisa dibaca. Coba lagi nanti.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 401 && tokenProvider() != null) {
      onUnauthorized?.call();
    }
    throw ApiException(
      _errorMessage(response.statusCode, data),
      statusCode: response.statusCode,
      body: data,
    );
  }

  static String _errorMessage(int status, Object? data) {
    if (data is Map) {
      if (data['detail'] != null) return data['detail'].toString();
      for (final value in data.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
        if (value is String) return value;
      }
    }
    return switch (status) {
      401 => 'Silakan login terlebih dahulu.',
      403 => 'Kamu tidak punya akses untuk aksi ini.',
      404 => 'Data tidak ditemukan.',
      >= 500 => 'Server sedang bermasalah. Coba lagi nanti.',
      _ => 'Terjadi kesalahan ($status).',
    };
  }
}
