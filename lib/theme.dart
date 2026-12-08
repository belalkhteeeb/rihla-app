import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ألوان هوية "في الرحلة"
class RihlaColors {
  static const green = Color(0xFF82B12A);
  static const greenDark = Color(0xFF5E8A12);
  static const ink = Color(0xFF1E2318);
  static const paper = Color(0xFFF7F8F2);
  static const dot = Color(0xFFD9DCD0);
  static const gold = Color(0xFFE8B931);
  static const soft = Color(0xFFEDF3DF);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: RihlaColors.green,
    primary: RihlaColors.green,
    surface: Colors.white,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: RihlaColors.paper,
  );
  return base.copyWith(
    textTheme: GoogleFonts.tajawalTextTheme(base.textTheme).apply(
      bodyColor: RihlaColors.ink,
      displayColor: RihlaColors.ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: RihlaColors.paper,
      foregroundColor: RihlaColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.tajawal(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: RihlaColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE3E6DA)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: RihlaColors.soft,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
