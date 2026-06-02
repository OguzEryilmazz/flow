import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Renkler — light
  static const Color background = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF0D1B2A);
  static const Color waterBlue = Color(0xFF4FC3F7);
  static const Color waterBlueDark = Color(0xFF0288D1);
  static const Color planetGreen = Color(0xFF66BB6A);
  static const Color planetDry = Color(0xFFBCAAA4);
  static const Color planetBrown = Color(0xFF8D6E63);
  static const Color surfaceLight = Color(0xFFF5F9FF);
  static const Color borderLight = Color(0xFFE3EDF7);
  static const Color textSecondary = Color(0xFF6B8CAE);

  // Renkler — dark
  static const Color backgroundDark = Color(0xFF0D1B2A);
  static const Color surfaceDark = Color(0xFF152535);
  static const Color borderDark = Color(0xFF1E3448);
  static const Color textDarkMode = Color(0xFFE8F4FD);
  static const Color textSecondaryDark = Color(0xFF7FA8C9);

  static ThemeData get lightTheme => _buildTheme(false);
  static ThemeData get darkTheme => _buildTheme(true);

  static ThemeData _buildTheme(bool isDark) {
    final bg = isDark ? backgroundDark : background;
    final surface = isDark ? surfaceDark : surfaceLight;
    final border = isDark ? borderDark : borderLight;
    final text = isDark ? textDarkMode : textDark;
    final textSec = isDark ? textSecondaryDark : textSecondary;

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: waterBlue,
        secondary: planetGreen,
        surface: surface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: text,
        error: Colors.redAccent,
        onError: Colors.white,
      ),
      textTheme: GoogleFonts.dmSansTextTheme().copyWith(
        displayLarge: GoogleFonts.dmSans(
            fontSize: 32, fontWeight: FontWeight.w700, color: text),
        displayMedium: GoogleFonts.dmSans(
            fontSize: 24, fontWeight: FontWeight.w600, color: text),
        bodyLarge: GoogleFonts.dmSans(
            fontSize: 16, fontWeight: FontWeight.w400, color: text),
        bodyMedium: GoogleFonts.dmSans(
            fontSize: 14, fontWeight: FontWeight.w400, color: textSec),
        labelLarge: GoogleFonts.dmSans(
            fontSize: 14, fontWeight: FontWeight.w600, color: text),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: waterBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.dmSans(
              fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: IconThemeData(color: text),
      ),
      dividerColor: border,
    );
  }
}