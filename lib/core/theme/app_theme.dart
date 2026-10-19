import 'package:flutter/material.dart';

class AppTheme {
  // Brand delivery colors
  static const Color brandPrimary = Color(0xFFE8493F);
  static const Color brandSecondary = Color(0xFFFF8A3D);

  // Status indicators (Semantic tokens)
  static const Color statusOnTimeLight = Color(0xFF1B8755);
  static const Color statusOnTimeDark = Color(0xFF4ADE80);
  static const Color statusLateLight = Color(0xFFDC2626);
  static const Color statusLateDark = Color(0xFFF87171);
  static const Color statusSkippedLight = Color(0xFFD97706);
  static const Color statusSkippedDark = Color(0xFFFBBF24);

  // VIP Badges
  static const Color vipGoldLight = Color(0xFFB45309);
  static const Color vipGoldDark = Color(0xFFFCD34D);
  static const Color vipBgLight = Color(0xFFFEF3C7);
  static const Color vipBgDark = Color(0xFF78350F);

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: brandPrimary,
      primary: brandPrimary,
      secondary: brandSecondary,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: brandPrimary,
      primary: const Color(0xFFFF7D73),
      secondary: const Color(0xFFFFA86B),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    cardTheme: const CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
  );
}
