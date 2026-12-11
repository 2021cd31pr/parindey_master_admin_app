import 'package:flutter/material.dart';

class AppTheme {
  // Muted Minimal Palette
  static const Color backgroundColor = Color(0xFFF1F5F9); // Muted slate gray
  static const Color surfaceColor = Color(0xFFFFFFFF);     // Pure white
  static const Color textPrimary = Color(0xFF0F172A);      // Dark slate text
  static const Color textSecondary = Color(0xFF64748B);    // Cool grey text
  static const Color primaryAccent = Color(0xFF4F46E5);    // Muted indigo accent
  static const Color borderLight = Color(0xFFE2E8F0);      // Soft slate border

  // Muted status colors
  static const Color successBg = Color(0xFFECFDF5);
  static const Color successText = Color(0xFF059669);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningText = Color(0xFFD97706);
  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color errorText = Color(0xFFDC2626);

  static ThemeData get mutedSaasTheme {
    return ThemeData.light().copyWith(
      scaffoldBackgroundColor: backgroundColor,
      primaryColor: primaryAccent,
      colorScheme: const ColorScheme.light(
        primary: primaryAccent,
        secondary: textSecondary,
        surface: surfaceColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceColor,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryAccent,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
    );
  }
}
