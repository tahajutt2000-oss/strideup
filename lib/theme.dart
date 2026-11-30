import 'package:flutter/material.dart';

/// Colour palette of the app.
class C {
  static const bg = Color(0xFF0D0E12);
  static const surface = Color(0xFF16181F);
  static const surface2 = Color(0xFF1F222B);
  static const line = Color(0xFF2A2E39);
  static const accent = Color(0xFFC8FF3E); // lime
  static const accent2 = Color(0xFF38E1C6); // teal
  static const warn = Color(0xFFFF7A59); // coral
  static const purple = Color(0xFFA88BFF);
  static const muted = Color(0xFF8D93A3);
}

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.accent,
      onPrimary: Colors.black,
      secondary: C.accent2,
      surface: C.surface,
      onSurface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.surface,
      indicatorColor: C.accent.withOpacity(0.16),
      height: 68,
    ),
  );
}

ButtonStyle primaryButton({double height = 54}) => FilledButton.styleFrom(
      backgroundColor: C.accent,
      foregroundColor: Colors.black,
      minimumSize: Size.fromHeight(height),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
    );

Color sessionColor(String type) {
  switch (type) {
    case 'Easy run':
      return C.accent2;
    case 'Intervals':
      return C.warn;
    case 'Tempo':
      return const Color(0xFFFFB84D);
    case 'Strength':
      return C.purple;
    case 'Long run':
      return C.accent;
    default:
      return C.muted;
  }
}
