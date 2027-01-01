import 'package:flutter/material.dart';
import '../models/hike.dart';

class AppTheme {
  // Brand Palette (Forest Green + Warm Trail Brown)
  static const Color forestGreen = Color(0xFF1B4D3E);
  static const Color forestGreenDark = Color(0xFF103328);
  static const Color forestGreenLight = Color(0xFF286B57);
  static const Color sageGreen = Color(0xFFE8EFE9);
  static const Color mintAccent = Color(0xFF48A878);
  static const Color trailBrown = Color(0xFF7A4E2D);
  static const Color trailBrownDark = Color(0xFF56351D);
  static const Color trailBrownSoft = Color(0xFFF1E8DE);
  static const Color earthAmber = Color(0xFF9C622B);
  static const Color amberLight = Color(0xFFF5E9DA);
  static const Color crimsonAlert = Color(0xFFDC2626);
  static const Color crimsonLight = Color(0xFFFEE2E2);

  // Neutral Palette (Warm Off-White & Earthy Sand)
  static const Color background = Color(0xFFF7F4EE);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFEFE9DF);
  static const Color borderSubtle = Color(0xFFE2D9CC);
  static const Color textPrimary = Color(0xFF1E241E);
  static const Color textSecondary = Color(0xFF625A50);
  static const Color textMuted = Color(0xFF938A7E);

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: forestGreen,
        primary: forestGreen,
        onPrimary: Colors.white,
        primaryContainer: sageGreen,
        onPrimaryContainer: forestGreenDark,
        secondary: mintAccent,
        onSecondary: Colors.white,
        surface: surface,
        onSurface: textPrimary,
      ),
      scaffoldBackgroundColor: background,
      fontFamily: null,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0.5,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        disabledColor: borderSubtle,
        selectedColor: forestGreen,
        secondarySelectedColor: forestGreen,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: borderSubtle),
        ),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: forestGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: trailBrown,
          side: const BorderSide(color: trailBrown, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: const TextStyle(
          color: textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        prefixIconColor: trailBrown,
        suffixIconColor: trailBrown,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: trailBrown, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: trailBrownDark,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: const Color(0xFFFFD166),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        showCloseIcon: true,
        closeIconColor: Colors.white70,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 4,
        indicatorColor: sageGreen,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: forestGreen,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: forestGreen, size: 24);
          }
          return const IconThemeData(color: textSecondary, size: 24);
        }),
      ),
    );
  }

  static Color difficultyColor(HikeDifficulty difficulty) {
    switch (difficulty) {
      case HikeDifficulty.easy:
        return const Color(0xFF1E7E34);
      case HikeDifficulty.moderate:
        return trailBrown;
      case HikeDifficulty.difficult:
        return const Color(0xFFDC2626);
    }
  }

  static Color difficultyBackgroundColor(HikeDifficulty difficulty) {
    switch (difficulty) {
      case HikeDifficulty.easy:
        return const Color(0xFFE8F5E9);
      case HikeDifficulty.moderate:
        return trailBrownSoft;
      case HikeDifficulty.difficult:
        return const Color(0xFFFEE2E2);
    }
  }
}
