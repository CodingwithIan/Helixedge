import 'package:flutter/material.dart';

class AppTheme {
  static const Color paperWhite = Color(0xFFF9F9F6);
  static const Color obsidianInk = Color(0xFF1A1A1A);
  static const Color surgicalTeal = Color(0xFF0D9488);
  static const Color softenedCrimson = Color(0xFFE11D48);
  static const Color slate300 = Color(0xFFCBD5E1);

  static final ThemeData victorianLedger = ThemeData(
    scaffoldBackgroundColor: paperWhite,
    primaryColor: obsidianInk,
    colorScheme: const ColorScheme.light(
      primary: obsidianInk,
      secondary: surgicalTeal,
      error: softenedCrimson,
      surface: paperWhite,
      onPrimary: paperWhite,
      onSecondary: paperWhite,
      onError: paperWhite,
      onSurface: obsidianInk,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paperWhite,
      foregroundColor: obsidianInk,
      elevation: 0,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: slate300, width: 1)),
      titleTextStyle: TextStyle(
        fontFamily: 'Playfair Display', // Target Serif
        color: obsidianInk,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Playfair Display',
        color: obsidianInk,
        fontWeight: FontWeight.bold,
      ),
      displayMedium: TextStyle(
        fontFamily: 'Playfair Display',
        color: obsidianInk,
        fontWeight: FontWeight.bold,
      ),
      displaySmall: TextStyle(
        fontFamily: 'Playfair Display',
        color: obsidianInk,
        fontWeight: FontWeight.bold,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Playfair Display',
        color: obsidianInk,
        fontWeight: FontWeight.bold,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'Playfair Display',
        color: obsidianInk,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Playfair Display',
        color: obsidianInk,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: TextStyle(fontFamily: 'Inter', color: obsidianInk),
      bodyMedium: TextStyle(fontFamily: 'Inter', color: obsidianInk),
      titleMedium: TextStyle(fontFamily: 'Inter', color: obsidianInk),
      titleSmall: TextStyle(fontFamily: 'Inter', color: obsidianInk),
      bodySmall: TextStyle(fontFamily: 'Inter', color: obsidianInk),
      labelLarge: TextStyle(
        fontFamily: 'JetBrains Mono',
        color: obsidianInk,
      ), // Monospace for Buttons/Labels
      labelSmall: TextStyle(fontFamily: 'JetBrains Mono', color: obsidianInk),
    ),
    cardTheme: const CardThemeData(
      color: paperWhite,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: slate300, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: slate300, width: 1),
      ),
      backgroundColor: paperWhite,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: paperWhite,
        backgroundColor: obsidianInk,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: obsidianInk,
        side: const BorderSide(color: obsidianInk, width: 1),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: obsidianInk,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
