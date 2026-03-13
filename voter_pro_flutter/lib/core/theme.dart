import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Sky Blue (Brand) Palette
  static const Color brand50 = Color(0xFFF0F9FF);
  static const Color brand100 = Color(0xFFE0F2FE);
  static const Color brand200 = Color(0xFFBAE6FD);
  static const Color brand300 = Color(0xFF7DD3FC);
  static const Color brand400 = Color(0xFF38BDF8);
  static const Color brand500 = Color(0xFF0EA5E9);
  static const Color brand600 = Color(0xFF0284C7); // Primary
  static const Color brand700 = Color(0xFF0369A1); // Darker
  static const Color brand800 = Color(0xFF075985);
  static const Color brand900 = Color(0xFF0C4A6E);
  static const Color brand950 = Color(0xFF082F49);

  static const Color primaryColor = brand600;
  static const Color primaryDark = brand700;
  static const Color accentColor = brand400;
  static const Color successColor = Color(0xFF138808); // Keeping Government Green for success
  static const Color errorColor = Color(0xFFDC3545);
  static const Color warningColor = Color(0xFFFFC107);

  // Light background palette
  static const Color lightBg = brand50; // Use soft blue for background
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFEAECEE);

  static const LinearGradient softBlueGradient = LinearGradient(
    colors: [brand50, Colors.white],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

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
