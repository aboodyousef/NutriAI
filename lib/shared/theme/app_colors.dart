import 'package:flutter/material.dart';

/// Centralized tokens for NutriAI's new "living signal" identity: deep
/// mineral teal, vivid seed-lime, and warm mineral neutrals.
abstract final class AppColors {
  // Brand.
  static const Color primary = Color(0xFF17665C);
  static const Color onPrimary = Color(0xFFFFFEFC);
  static const Color accent = Color(0xFFD9F477);
  static const Color onAccent = Color(0xFF142B2D);
  static const Color forest = Color(0xFF102B30);
  static const Color mint = Color(0xFF88D5B5);
  static const Color coral = Color(0xFFE38B68);

  // Warm mineral canvas and fresh, low-contrast surfaces.
  static const Color background = Color(0xFFF4F6F1);
  static const Color surface = Color(0xFFFFFEFC);
  static const Color surfaceSecondary = Color(0xFFE8EFE9);
  static const Color surfaceTertiary = Color(0xFFD9E8DD);
  static const Color imageScrim = Color(0xFF0B1E21);

  // Content.
  static const Color textPrimary = Color(0xFF172B2C);
  static const Color textSecondary = Color(0xFF667776);
  static const Color onSurface = textPrimary;
  static const Color onError = Color(0xFFFFFEFA);

  // Data visualization and feedback.
  static const Color border = Color(0xFFD8E2DC);
  static const Color error = Color(0xFFB94D4B);
  static const Color success = Color(0xFF31846C);
  static const Color warning = Color(0xFF9A652C);
  static const Color protein = Color(0xFF238A7C);
  static const Color carbohydrate = Color(0xFFD1844F);
  static const Color fat = Color(0xFF8178B3);

  // Utility.
  static const Color transparent = Colors.transparent;
}
