import 'package:flutter/material.dart';

/// Warna diambil dari static/style.css situs web PUNGUT supaya tampilan selaras.
class PungutColors {
  static const ink = Color(0xFF1C2A21);
  static const green = Color(0xFF344C3D); // Evergreen
  static const deepGreen = Color(0xFF344C3D);
  static const moss = Color(0xFF738A6E);
  static const sage = Color(0xFF8EA58C);
  static const mint = Color(0xFFBFCFBB);
  static const softGreen = Color(0xFFE7EEE6);
  static const background = Color(0xFFF3F6F3); // Sage Hint
  static const line = Color(0xFFDDE6DC);
  static const muted = Color(0xFF69776D);
  static const orange = Color(0xFFD65B3B);
}

ThemeData buildPungutTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: PungutColors.green,
    primary: PungutColors.green,
    secondary: PungutColors.orange,
    surface: Colors.white,
    onSurface: PungutColors.ink,
    outlineVariant: PungutColors.line,
  );

  // Judul memakai huruf serif seperti Georgia di situs web.
  const serif = TextStyle(fontFamily: 'serif', color: PungutColors.ink);

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: PungutColors.background,
    textTheme: const TextTheme(
      headlineMedium: serif,
      headlineSmall: serif,
      titleLarge: serif,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: PungutColors.background,
      foregroundColor: PungutColors.ink,
      surfaceTintColor: Colors.transparent,
      shape: Border(
        bottom: BorderSide(color: Color(0x24000000), width: 0.8),
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'serif',
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: PungutColors.ink,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: PungutColors.softGreen,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: PungutColors.line),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: PungutColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: PungutColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(color: PungutColors.green, width: 1.5),
      ),
      labelStyle: TextStyle(color: PungutColors.muted),
      hintStyle: TextStyle(color: PungutColors.muted, fontSize: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: const BorderSide(color: PungutColors.line),
      ),
    ),
  );
}
