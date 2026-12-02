import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Sky Blue (Brand) Palette — preserved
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
  static const Color successColor = Color(0xFF138808); // Government Green
  static const Color errorColor = Color(0xFFDC3545);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color warningDark = Color(0xFFB45309);

  // Semantic Neutrals & Surfaces
  static const Color lightBg = brand50;
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF475569);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);

  // Gradients & Shadows (within existing Sky Blue theme)
  static const LinearGradient softBlueGradient = LinearGradient(
    colors: [brand50, Colors.white],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [brand800, brand700, brand600],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: brand900.withValues(alpha: 0.05),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: brand900.withValues(alpha: 0.02),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get floatingShadow => [
        BoxShadow(
          color: brand950.withValues(alpha: 0.10),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static const double pagePadding = 16.0;
  static const double cardRadius = 16.0;

  static TextStyle headingStyle({
    double size = 18,
    FontWeight weight = FontWeight.w600,
    Color color = inkPrimary,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle bodyStyle({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = inkSecondary,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static TextStyle numberStyle({
    double size = 24,
    FontWeight weight = FontWeight.w600,
    Color color = inkPrimary,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextTheme _buildTextTheme() {
    return GoogleFonts.interTextTheme().copyWith(
      displayLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: inkPrimary),
      displayMedium: GoogleFonts.inter(fontWeight: FontWeight.w600, color: inkPrimary),
      displaySmall: GoogleFonts.inter(fontWeight: FontWeight.w600, color: inkPrimary),
      headlineLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: inkPrimary),
      headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w600, color: inkPrimary),
      headlineSmall: GoogleFonts.inter(fontWeight: FontWeight.w500, color: inkPrimary),
      titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, color: inkPrimary),
      titleMedium: GoogleFonts.inter(fontWeight: FontWeight.w500, color: inkPrimary),
      titleSmall: GoogleFonts.inter(fontWeight: FontWeight.w500, color: inkPrimary),
      bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, color: inkPrimary),
      bodyMedium: GoogleFonts.inter(fontWeight: FontWeight.w400, color: inkSecondary),
      bodySmall: GoogleFonts.inter(fontWeight: FontWeight.w400, color: inkMuted),
      labelLarge: GoogleFonts.inter(fontWeight: FontWeight.w500, color: inkPrimary),
      labelMedium: GoogleFonts.inter(fontWeight: FontWeight.w400, color: inkMuted),
      labelSmall: GoogleFonts.inter(fontWeight: FontWeight.w400, color: inkMuted),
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
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: -0.2,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: lightSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cardRadius),
            side: const BorderSide(color: lightBorder, width: 1),
          ),
          margin: EdgeInsets.zero,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryDark,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryDark,
            side: const BorderSide(color: lightBorder),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceSubtle,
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
            borderSide: const BorderSide(color: primaryColor, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: errorColor, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: errorColor, width: 1.8),
          ),
          labelStyle: GoogleFonts.inter(color: inkMuted, fontSize: 14, fontWeight: FontWeight.w500),
          hintStyle: GoogleFonts.inter(color: inkMuted.withValues(alpha: 0.7), fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: brand900,
          contentTextStyle: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: lightSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titleTextStyle: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: inkPrimary),
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: lightSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shadowColor: brand950.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: brand100),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: inkPrimary,
          ),
          labelTextStyle: WidgetStatePropertyAll(
            GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: inkPrimary,
            ),
          ),
        ),
        dropdownMenuTheme: DropdownMenuThemeData(
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: inkPrimary,
          ),
          menuStyle: MenuStyle(
            backgroundColor: const WidgetStatePropertyAll(lightSurface),
            surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
            elevation: const WidgetStatePropertyAll(8),
            shadowColor: WidgetStatePropertyAll(brand950.withValues(alpha: 0.12)),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: brand100),
              ),
            ),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: lightBorder,
          thickness: 1,
          space: 1,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: lightSurface,
          selectedItemColor: primaryDark,
          unselectedItemColor: inkMuted,
          elevation: 8,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
          unselectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
        ),
        dividerColor: lightBorder,
      );

  static ThemeData get darkTheme => lightTheme;
}
