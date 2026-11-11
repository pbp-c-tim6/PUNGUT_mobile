import 'package:flutter/material.dart';

/// Warna diambil dari static/style.css situs web PUNGUT supaya tampilan selaras.
class PungutColors {
  static const ink = Color(0xFF183B32);
  static const green = Color(0xFF2F7756);
  static const deepGreen = Color(0xFF295345);
  static const softGreen = Color(0xFFEAF1EC);
  static const background = Color(0xFFF7F8F6);
  static const line = Color(0xFFDCE4DC);
  static const muted = Color(0xFF697770);
  static const orange = Color(0xFFD65B3B);
}

ThemeData buildPungutTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: PungutColors.green,
    primary: PungutColors.green,
    secondary: PungutColors.orange,
    surface: PungutColors.background,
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
      titleTextStyle: TextStyle(
        fontFamily: 'serif',
        fontSize: 22,
        fontWeight: FontWeight.w600,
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
        borderRadius: BorderRadius.all(Radius.circular(14)),
        side: BorderSide(color: PungutColors.line),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
    ),
  );
}
