import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// CarGo's fixed typography hierarchy, backed by Inter.
///
/// Feature widgets should read these styles from `Theme.of(context).textTheme`
/// so accessibility text scaling and theme overrides continue to work.
abstract final class AppTypography {
  static TextTheme get textTheme =>
      const TextTheme(
        displayLarge: TextStyle(
          fontSize: 40,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.2,
        ),
        displayMedium: TextStyle(
          fontSize: 36,
          height: 1.12,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
        ),
        displaySmall: TextStyle(
          fontSize: 32,
          height: 1.15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
        ),
        headlineLarge: TextStyle(
          fontSize: 32,
          height: 1.18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.7,
        ),
        headlineMedium: TextStyle(
          fontSize: 26,
          height: 1.22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.45,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          height: 1.28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          height: 1.3,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          height: 1.35,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        titleSmall: TextStyle(
          fontSize: 15,
          height: 1.35,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w400,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.5,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.45,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.1,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          height: 1.25,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.05,
        ),
        labelMedium: TextStyle(
          fontSize: 13,
          height: 1.3,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          height: 1.3,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.15,
        ),
      ).apply(
        fontFamily: 'Inter',
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      );
}

/// Semantic aliases that keep feature code aligned with the product hierarchy.
extension AppTextThemeX on TextTheme {
  TextStyle get display => displayLarge!;
  TextStyle get h1 => headlineLarge!;
  TextStyle get h2 => headlineMedium!;
  TextStyle get h3 => headlineSmall!;
  TextStyle get body => bodyLarge!;
  TextStyle get caption => bodySmall!;
  TextStyle get button => labelLarge!;
}
