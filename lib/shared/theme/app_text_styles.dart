import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralized typographic scale for NutriAI.
///
/// The platform's native UI font is used first (Roboto on Android, San
/// Francisco on iOS), backed by explicit cross-platform fallbacks. This keeps
/// typography modern and readable without introducing bundled font assets.
abstract final class AppTextStyles {
  static const List<String> _fontFamilyFallback = <String>[
    'Roboto',
    'SF Pro Text',
    'Helvetica Neue',
    'Arial',
  ];

  // Display.
  static const TextStyle displayLarge = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 52,
    fontWeight: FontWeight.w700,
    height: 1.08,
    letterSpacing: -1.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 42,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -1,
    color: AppColors.textPrimary,
  );

  static const TextStyle displaySmall = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.14,
    letterSpacing: -0.8,
    color: AppColors.textPrimary,
  );

  // Headlines.
  static const TextStyle headlineLarge = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 27,
    fontWeight: FontWeight.w700,
    height: 1.22,
    letterSpacing: -0.45,
    color: AppColors.textPrimary,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 23,
    fontWeight: FontWeight.w600,
    height: 1.27,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  // Titles.
  static const TextStyle titleLarge = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 21,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.25,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.1,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  // Body.
  static const TextStyle bodyLarge = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0.1,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.55,
    letterSpacing: 0.1,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0.2,
    color: AppColors.textSecondary,
  );

  // Labels.
  static const TextStyle labelLarge = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0.1,
    color: AppColors.textPrimary,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.33,
    letterSpacing: 0.2,
    color: AppColors.textSecondary,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.3,
    color: AppColors.textSecondary,
  );

  /// Uppercase product eyebrow used above section and screen titles.
  static const TextStyle eyebrow = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 1.7,
    color: AppColors.primary,
  );

  /// Large tabular-style value for hero metrics and date treatments.
  static const TextStyle numericLarge = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 44,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -1.4,
    color: AppColors.textPrimary,
  );

  static const TextStyle numericMedium = TextStyle(
    fontFamilyFallback: _fontFamilyFallback,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -0.7,
    color: AppColors.textPrimary,
  );

  /// Material [TextTheme] composed from the tokens above.
  static const TextTheme textTheme = TextTheme(
    displayLarge: displayLarge,
    displayMedium: displayMedium,
    displaySmall: displaySmall,
    headlineLarge: headlineLarge,
    headlineMedium: headlineMedium,
    headlineSmall: headlineSmall,
    titleLarge: titleLarge,
    titleMedium: titleMedium,
    titleSmall: titleSmall,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    bodySmall: bodySmall,
    labelLarge: labelLarge,
    labelMedium: labelMedium,
    labelSmall: labelSmall,
  );
}
