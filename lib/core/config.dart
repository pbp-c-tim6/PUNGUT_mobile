/// Alamat server Django.
///
/// Default ke PWS (dipakai APK release). Untuk tes ke Django lokal:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000   (emulator Android)
///   flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
class AppConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://muhammad-sabri51-pungut.pws.cs.ui.ac.id',
  );

  /// Ubah path relatif dari server (mis. "/media/foto.jpg") jadi URL lengkap.
  static String absoluteUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    final path = pathOrUrl.startsWith('/') ? pathOrUrl : '/$pathOrUrl';
    return '$baseUrl$path';
  }
}
