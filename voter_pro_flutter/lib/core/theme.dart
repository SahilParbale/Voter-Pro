import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Vibrant Orange Theme (Government Official & Modern)
  static const Color primaryColor = Color(0xFFF47C20); // Vibrant Orange
  static const Color primaryDark = Color(0xFFE06B17); // Deep Orange
  static const Color accentColor = Color(0xFF138808); // Green
  static const Color successColor = Color(0xFF28A745); // Green Action Button
  static const Color errorColor = Color(0xFFDC3545); // Red
  static const Color warningColor = Color(0xFFFFC107); // Yellow

  // Light background palette
  static const Color lightBg = Color(0xFFF4F8FB); // Very light greyish blue
  static const Color lightSurface = Color(0xFFFFFFFF); // Pure White Surface
  static const Color lightBorder = Color(0xFFEAECEE); // Very subtle border

  static TextTheme _buildTextTheme() {
    return GoogleFonts.interTextTheme().copyWith(
      displayLarge: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87),
      displayMedium: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87),
      displaySmall: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87),
      headlineLarge: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.black87),
      headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black87),
      headlineSmall: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black87),
      titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black87),
      titleMedium: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black87),
      titleSmall: GoogleFonts.inter(fontWeight: FontWeight.w500, color: Colors.black87),
      bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, color: Colors.black87),
      bodyMedium: GoogleFonts.inter(fontWeight: FontWeight.w400, color: Colors.black87),
      bodySmall: GoogleFonts.inter(fontWeight: FontWeight.w400, color: Colors.black54),
      labelLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.black87),
      labelMedium: GoogleFonts.inter(fontWeight: FontWeight.w500, color: Colors.black54),
      labelSmall: GoogleFonts.inter(fontWeight: FontWeight.w500, color: Colors.black54),
    );
  }

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
      primary: primaryColor,
      secondary: accentColor,
      surface: lightSurface,
      error: errorColor,
    ),
    scaffoldBackgroundColor: lightBg,
    textTheme: _buildTextTheme(),
    appBarTheme: AppBarTheme(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: lightSurface,
      elevation: 0, 
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: successColor, 
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: lightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      labelStyle: const TextStyle(color: Colors.black54, fontSize: 14),
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: lightSurface,
      selectedItemColor: primaryColor,
      unselectedItemColor: Color(0xFF9E9E9E),
      elevation: 8,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
      unselectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    ),
    dividerColor: lightBorder,
  );

  static ThemeData get darkTheme => lightTheme; 
}
