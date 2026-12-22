import 'package:flutter/material.dart';

class GpsCamColors {
  static const background = Color(0xFF00170E);
  static const surface = Color(0xFF062318);
  static const surfaceRaised = Color(0xFF0A2D1D);
  static const lime = Color(0xFFB7F000);
  static const limeSoft = Color(0xFF9CDD00);
  static const white = Color(0xFFF5F7F3);
  static const muted = Color(0xFF9EAAA1);
  static const line = Color(0x334D6C59);
  static const danger = Color(0xFFFF5B55);
}

class GpsCamTheme {
  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: GpsCamColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: GpsCamColors.lime,
      brightness: Brightness.dark,
      surface: GpsCamColors.surface,
      primary: GpsCamColors.lime,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: GpsCamColors.background,
      foregroundColor: GpsCamColors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: GpsCamColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dividerColor: GpsCamColors.line,
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: GpsCamColors.white),
      bodySmall: TextStyle(color: GpsCamColors.muted),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, color: GpsCamColors.white),
      titleMedium: TextStyle(fontWeight: FontWeight.w600, color: GpsCamColors.white),
    ),
  );
}
