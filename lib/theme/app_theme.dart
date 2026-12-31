import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  static const Color background = Color(0xFFF7F9F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF246B45);
  static const Color primaryDark = Color(0xFF1D5637);
  static const Color primarySoft = Color(0xFFDCEBDD);
  static const Color primarySoftBorder = Color(0xFFC5DEC7);
  static const Color heading = Color(0xFF1D2922);
  static const Color textSecondary = Color(0xFF78847B);
  static const Color border = Color(0xFFE7ECE7);

  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color emeraldText = Color(0xFF047857);
  static const Color emeraldBorder = Color(0xFFA7F3D0);

  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberText = Color(0xFF92400E);
  static const Color amberBorder = Color(0xFFFDE68A);

  static const Color skyBg = Color(0xFFF0F9FF);
  static const Color skyText = Color(0xFF0369A1);
  static const Color skyBorder = Color(0xFFBAE6FD);

  static const Color indigoBg = Color(0xFFEEF2FF);
  static const Color indigoText = Color(0xFF4338CA);
  static const Color indigoBorder = Color(0xFFC7D2FE);

  static const Color tealBg = Color(0xFFF0FDFA);
  static const Color tealText = Color(0xFF0F766E);
  static const Color tealBorder = Color(0xFF99F6E4);

  static const Color roseBg = Color(0xFFFFF1F2);
  static const Color roseText = Color(0xFFBE123C);
  static const Color roseBorder = Color(0xFFFECDD3);
}

enum AgriTone { green, amber, sky, indigo, teal, rose, slate }

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final baseText = GoogleFonts.poppinsTextTheme().apply(
      bodyColor: AppColors.heading,
      displayColor: AppColors.heading,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.primarySoft,
        onSecondary: AppColors.primary,
        surface: AppColors.surface,
        onSurface: AppColors.heading,
        error: AppColors.roseText,
      ),
      textTheme: baseText,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.heading,
          fontSize: 18,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.roseText),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.heading,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: baseText.labelLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}

