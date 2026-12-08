import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color bgSoftBlueTop = Color(0xFFF4F7FC);
  static const Color bgSoftBlueBottom = Color(0xFFE6EEF9);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color navyPrimary = Color(0xFF284B82);
  static const Color tealActive = Color(0xFF1F7A8C);
  static const Color orangeAction = Color(0xFFF28C28);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color badgeSoftGreen = Color(0xFFE6F4EA);
  static const Color badgeTextGreen = Color(0xFF1E7E34);
  static const Color badgeSoftBlue = Color(0xFFE8F0FE);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bgSoftBlueTop,
      colorScheme: ColorScheme.fromSeed(
        seedColor: navyPrimary,
        primary: navyPrimary,
        secondary: orangeAction,
        surface: surfaceWhite,
      ),
      textTheme: GoogleFonts.poppinsTextTheme().apply(
        bodyColor: textDark,
        displayColor: textDark,
      ),
    );
  }
}