import 'package:flutter/material.dart';

import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';

enum NutriSurfaceTone { base, raised, accent, muted }

/// Reusable surface primitive for the editorial layout system.
class NutriSurface extends StatelessWidget {
  const NutriSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.spaceLg),
    this.radius = AppTheme.radiusXl,
    this.tone = NutriSurfaceTone.base,
    this.gradient,
    this.borderColor,
    this.boxShadow,
    this.clipBehavior = Clip.none,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final NutriSurfaceTone tone;
  final Gradient? gradient;
  final Color? borderColor;
  final List<BoxShadow>? boxShadow;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final decoration = switch (tone) {
      NutriSurfaceTone.base => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      NutriSurfaceTone.raised => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? AppColors.border.withValues(alpha: 0.85),
        ),
        boxShadow: boxShadow ?? AppTheme.softShadow,
      ),
      NutriSurfaceTone.accent => BoxDecoration(
        gradient:
            gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.surfaceSecondary, AppColors.surface],
            ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? AppColors.primary.withValues(alpha: 0.12),
        ),
        boxShadow:
            boxShadow ??
            <BoxShadow>[
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.05),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
      ),
      NutriSurfaceTone.muted => BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? AppColors.border.withValues(alpha: 0.6),
        ),
      ),
    };

    return Container(
      padding: padding,
      clipBehavior: clipBehavior,
      decoration: decoration,
      child: child,
    );
  }
}
