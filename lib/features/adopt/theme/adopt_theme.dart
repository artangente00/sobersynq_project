// lib/features/adopt/theme/adopt_theme.dart

import 'package:flutter/material.dart';

/// SoberSynq Adopt Feature — Brand Colors
/// Matches sobersynq.org
class AdoptTheme {
  // Palette matched to the provided paw image:
  // deep teal -> aqua teal gradient + paw orange accent.
  static const Color navy = Color(0xFF357F8B);
  static const Color teal = Color(0xFF46A8AF);
  static const Color gold = Color(0xFFFF7A12);
  static const Color background = Color(0xFFEAF7F8);
  static const Color textPrimary = Color(0xFF2C3E50);
  static const Color textSecondary = Color(0xFF7F8C8D);

  static ThemeData get theme => ThemeData(
    primaryColor: navy,
    colorScheme: const ColorScheme.light(
      primary: navy,
      secondary: teal,
      tertiary: gold,
    ),
    scaffoldBackgroundColor: background,
    fontFamily: 'SF Pro Display', // Falls back to system font
    appBarTheme: const AppBarTheme(
      backgroundColor: navy,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
  );
}
