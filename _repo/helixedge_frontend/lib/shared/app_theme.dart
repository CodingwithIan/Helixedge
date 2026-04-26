import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract class HelixColors {
  static const Color primary = Color(0xFF10BCAB);
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color backgroundDark = Color(0xFF102220);
  static const Color clinicalOffWhite = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color deepSlate = Color(0xFF0F172A);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate50 = Color(0xFFF8FAFC);

  static const Color softenedCrimson = Color(0xFFEF4444);
  static const Color clinicalAmber = Color(0xFFF59E0B);
  static const Color emerald = Color(0xFF10B981);
}

TextTheme _buildHelixTextTheme(TextTheme base, Color textColor) {
  return GoogleFonts.plusJakartaSansTextTheme(base).copyWith(
    displayLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: textColor,
    ),
    headlineMedium: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w600,
      color: textColor,
    ),
    bodyLarge: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w500,
      color: textColor,
    ),
    bodyMedium: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w400,
      color: textColor,
    ),
    bodySmall: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w400,
      color: textColor,
    ),
    labelSmall: GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w600,
      color: textColor,
      letterSpacing: 0.5,
    ),
  );
}

class HelixTheme {
  static ThemeData get lightTheme {
    final base = ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: HelixColors.backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: HelixColors.primary,
        secondary: HelixColors.deepSlate,
        error: HelixColors.softenedCrimson,
        surface: HelixColors.surface,
        onPrimary: Colors.white,
        onSurface: HelixColors.deepSlate,
      ),
      textTheme: _buildHelixTextTheme(base.textTheme, HelixColors.deepSlate),
      dividerColor: HelixColors.slate300,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: HelixColors.deepSlate),
      ),
    );
  }

  static ThemeData get darkTheme {
    return lightTheme;
  }
}
