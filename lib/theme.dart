import 'package:flutter/material.dart';

/// CHICKEN_ROAD preset (see design-system presets). Do not rename `presetName`.
class AppColors {
  AppColors._();

  static const String presetName = 'CHICKEN_ROAD';

  // Backgrounds / surfaces
  static const Color bgDeep = Color(0xFF10110D);
  static const Color bgLoaderTop = Color(0xFF15170F);
  static const Color surface = Color(0xFF20211A);
  static const Color surfaceAlt = Color(0xFF34352A);
  static const Color panelAlt = Color(0xFF2B3027);

  // Accents
  static const Color magenta = Color(0xFFD92E1E); // road hazard red
  static const Color magentaLight = Color(0xFFFF7A1A); // warm cone orange
  static const Color cyan = Color(0xFFFFF1B8); // painted road stripe
  static const Color yellow = Color(0xFFFFC928); // chicken / brand
  static const Color green = Color(0xFF6FD44B); // safe lane

  // Text
  static const Color textPrimary = Color(0xFFFFF7DA);
  static const Color textSecondary = Color(0xFFE3D8B7);
  static const Color textMuted = Color(0xFF9F9472);
  static const Color textFaint = Color(0xFF6D654D);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.yellow,
    brightness: Brightness.dark,
    primary: AppColors.yellow,
    secondary: AppColors.magentaLight,
    surface: AppColors.surface,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bgDeep,
    fontFamily: 'Roboto',
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w900,
        letterSpacing: 4,
        color: AppColors.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5,
        color: AppColors.textPrimary,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: AppColors.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: AppColors.textMuted,
      ),
    ),
  );
}
