import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TerronColors {
  // Primary greens - TERRON brand
  static const Color emerald = Color(0xFF059669);
  static const Color mint = Color(0xFF10B981);
  static const Color lightMint = Color(0xFF34D399);
  static const Color paleGreen = Color(0xFFECFDF5);

  // Background - dark slate theme
  static const Color darkBg = Color(0xFF0B1315);
  static const Color darkCard = Color(0xFF111A1C);
  static const Color darkSurface = Color(0xFF1A2628);
  static const Color darkBorder = Color(0xFF243030);

  // Accent colors
  static const Color cyan = Color(0xFF06B6D4);
  static const Color teal = Color(0xFF0D9488);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFE11D48);
  static const Color violet = Color(0xFF7C3AED);

  // Text colors
  static const Color textPrimary = Color(0xFFF0FDF4);
  static const Color textSecondary = Color(0xFF9DB3AE);
  static const Color textMuted = Color(0xFF4D6B65);

  // Status colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF06B6D4);
}

class TerronTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: TerronColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: TerronColors.emerald,
        secondary: TerronColors.mint,
        surface: TerronColors.darkCard,
        error: TerronColors.danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: TerronColors.textPrimary,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(
        const TextTheme(
          displayLarge: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: TerronColors.textPrimary,
            letterSpacing: -0.5,
          ),
          displayMedium: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: TerronColors.textPrimary,
          ),
          headlineLarge: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: TerronColors.textPrimary,
          ),
          headlineMedium: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: TerronColors.textPrimary,
          ),
          titleLarge: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: TerronColors.textPrimary,
          ),
          bodyLarge: TextStyle(
            fontSize: 14,
            color: TerronColors.textSecondary,
          ),
          bodyMedium: TextStyle(
            fontSize: 13,
            color: TerronColors.textSecondary,
          ),
          labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: TerronColors.darkBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: TerronColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: TerronColors.textPrimary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: TerronColors.darkCard,
        selectedItemColor: TerronColors.mint,
        unselectedItemColor: TerronColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: TerronColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: TerronColors.darkBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: TerronColors.emerald,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TerronColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TerronColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TerronColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TerronColors.mint, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TerronColors.danger),
        ),
        hintStyle: const TextStyle(color: TerronColors.textMuted, fontSize: 13),
        labelStyle: const TextStyle(color: TerronColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      dividerTheme: const DividerThemeData(
        color: TerronColors.darkBorder,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: TerronColors.darkCard,
        contentTextStyle: GoogleFonts.poppins(color: TerronColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
