import 'package:flutter/material.dart';

class AppTheme {
  // Couleurs principales - palette chaude africaine
  static const Color primary = Color(0xFFE85D04);       // Orange vif
  static const Color primaryDark = Color(0xFFD00000);   // Rouge profond
  static const Color primaryLight = Color(0xFFF48C06);  // Orange clair
  static const Color accent = Color(0xFFFFBA08);        // Jaune doré
  static const Color dark = Color(0xFF1A1A2E);          // Bleu nuit
  static const Color surface = Color(0xFFFAFAFA);
  static const Color cardBg = Colors.white;

  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      filled: true,
      fillColor: Colors.grey[50],
    ),
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: cardBg,
    ),
  );

  // Gradient principal
  static const LinearGradient mainGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );

  static const LinearGradient warmGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primary, primaryLight],
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFF48C06), Color(0xFFFFBA08)],
  );
}
