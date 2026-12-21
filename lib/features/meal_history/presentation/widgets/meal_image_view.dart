import 'dart:io';

import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';

/// Displays a meal photo from a remote URL or a local storage path.
///
/// When no image is available or loading fails, a neutral fallback is shown
/// instead of a broken state.
class MealImageView extends StatelessWidget {
  const MealImageView({
    super.key,
    required this.meal,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.fallback,
  });

  final Meal meal;
  final BoxFit fit;
  final int? cacheWidth;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final placeholder = fallback ?? _MealImageFallback(fit: fit);

    final url = meal.imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (context, error, stackTrace) => placeholder,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return placeholder;
        },
      );
    }

    final path = meal.imageStoragePath?.trim();
    if (path != null && path.isNotEmpty) {
      return Image.file(
        File(path),
        fit: fit,
        cacheWidth: cacheWidth,
        errorBuilder: (context, error, stackTrace) => placeholder,
      );
    }

    return placeholder;
  }
}

class _MealImageFallback extends StatelessWidget {
  const _MealImageFallback({required this.fit});

  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Icon(
          Icons.restaurant_outlined,
          size: 24,
          color: AppColors.textSecondary.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}
