import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_inline_empty_state.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal_food_item.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

import '../models/meal_date_format.dart';
import '../models/meal_period_display.dart';
import 'meal_image_view.dart';
import 'meal_nutrition_summary.dart';

/// Detail sheet opened from a Meal History card.
///
/// It renders only data stored on the meal. When no real nutrition exists, the
/// nutrition area explains that instead of showing estimates.
class MealDetailsSheet extends StatelessWidget {
  const MealDetailsSheet({super.key, required this.meal, this.onDelete});

  final Meal meal;
  final Future<void> Function()? onDelete;

  @override
  Widget build(BuildContext context) {
    final title = meal.displayName;
    final hasNutrition = meal.hasCompleteNutrition;
    final isConfirmed = meal.isConfirmed;
    final statusLabel = hasNutrition
        ? 'Estimated nutrition'
        : isConfirmed
        ? 'Confirmed'
        : meal.status.isNeedsReview
        ? 'Needs review'
        : 'Pending analysis';
    final statusTone = hasNutrition || isConfirmed
        ? NutriPillTone.success
        : meal.status.isNeedsReview
        ? NutriPillTone.warning
        : NutriPillTone.neutral;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusXxl),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: AppTheme.spaceSm),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
              ),
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SheetPhoto(meal: meal),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.spaceXl,
                        AppTheme.spaceXl,
                        AppTheme.spaceXl,
                        AppTheme.spaceXl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Wrap(
                            spacing: AppTheme.spaceSm,
                            runSpacing: AppTheme.spaceSm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              NutriPill(
                                label: meal.mealType.label,
                                icon: meal.mealType.icon,
                                tone: NutriPillTone.lime,
                                dense: true,
                              ),
                              NutriPill(
                                label: MealDateFormat.mealTime(meal.consumedAt),
                                icon: Icons.schedule_rounded,
                                dense: true,
                              ),
                              NutriPill(
                                label: statusLabel,
                                tone: statusTone,
                                dense: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          Text(
                            title,
                            style: AppTextStyles.displaySmall.copyWith(
                              fontSize: 26,
                              height: 1.08,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spaceXs),
                          Text(
                            MealDateFormat.mealDateTime(meal.consumedAt),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          if (meal.servingDescription != null ||
                              meal.servingGrams != null ||
                              meal.servingSize != null) ...<Widget>[
                            const SizedBox(height: AppTheme.spaceXs),
                            Text(
                              _servingLabel(meal),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.4,
                                fontSize: 11,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppTheme.spaceLg),
                          Divider(
                            color: AppColors.border.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          if (!hasNutrition) ...<Widget>[
                            NutriInlineEmptyState(
                              icon: Icons.insights_outlined,
                              message: isConfirmed
                                  ? 'This meal was confirmed, but the matched '
                                        'reference records did not provide every '
                                        'nutrient. Missing values stay '
                                        'unavailable.'
                                  : 'Nutrition analysis is not available for '
                                        'this meal yet. No values are estimated '
                                        'here.',
                            ),
                          ] else ...<Widget>[
                            MealNutritionSummary(
                              calories: meal.calories!,
                              proteinGrams: meal.proteinGrams!,
                              carbohydrateGrams: meal.carbohydrateGrams!,
                              fatGrams: meal.fatGrams!,
                            ),
                            const SizedBox(height: AppTheme.spaceSm),
                            Text(
                              'Estimated from USDA FoodData Central '
                              'reference records and confirmed portions. '
                              'These are not laboratory measurements.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary.withValues(
                                  alpha: 0.85,
                                ),
                                height: 1.4,
                                fontSize: 10,
                              ),
                            ),
                          ],
                          if (meal.foodItems.isNotEmpty) ...<Widget>[
                            const SizedBox(height: AppTheme.spaceLg),
                            _FoodItemsGroup(items: meal.foodItems),
                          ] else if (meal.detectedFoods.isNotEmpty) ...<Widget>[
                            const SizedBox(height: AppTheme.spaceLg),
                            _DetailGroup(
                              title: 'Detected foods',
                              values: meal.detectedFoods,
                              icon: Icons.restaurant_menu_rounded,
                            ),
                          ],
                          if (meal.ingredients.isNotEmpty) ...<Widget>[
                            const SizedBox(height: AppTheme.spaceLg),
                            _DetailGroup(
                              title: 'Ingredients',
                              values: meal.ingredients,
                              icon: Icons.eco_outlined,
                            ),
                          ],
                          if (onDelete != null) ...<Widget>[
                            const SizedBox(height: AppTheme.spaceLg),
                            Divider(
                              color: AppColors.border.withValues(alpha: 0.6),
                            ),
                            const SizedBox(height: AppTheme.spaceMd),
                            OutlinedButton.icon(
                              onPressed: () => _confirmDelete(context),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 17,
                              ),
                              label: const Text('Delete meal'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: BorderSide(
                                  color: AppColors.error.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                                minimumSize: const Size.fromHeight(48),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete meal?'),
        content: Text(
          'This will remove "${meal.displayName}" from your saved meal '
          'history. This cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onPrimary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || onDelete == null) {
      return;
    }

    if (context.mounted) {
      Navigator.of(context).pop<void>();
    }
    await onDelete!();
  }

  static String _servingLabel(Meal meal) {
    final parts = <String>[];
    final description = meal.servingDescription?.trim();
    if (description != null && description.isNotEmpty) {
      parts.add(description);
    }
    final grams = meal.servingGrams;
    if (grams != null) {
      final rounded = grams.roundToDouble();
      final value = rounded == grams
          ? rounded.toStringAsFixed(0)
          : grams.toStringAsFixed(1);
      parts.add('$value g');
    } else {
      final size = meal.servingSize;
      if (size != null) {
        final rounded = size.roundToDouble();
        final value = rounded == size
            ? rounded.toStringAsFixed(0)
            : size.toStringAsFixed(1);
        final unit = meal.servingUnit?.trim();
        parts.add(unit == null || unit.isEmpty ? value : '$value $unit');
      }
    }
    return parts.join(' · ');
  }
}

class _SheetPhoto extends StatelessWidget {
  const _SheetPhoto({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          MealImageView(
            meal: meal,
            cacheWidth: 1200,
            fallback: ColoredBox(
              color: AppColors.background,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.restaurant_outlined,
                      size: 32,
                      color: AppColors.textSecondary.withValues(alpha: 0.8),
                    ),
                    const SizedBox(height: AppTheme.spaceSm),
                    Text(
                      'Photo unavailable',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  AppColors.imageScrim.withValues(alpha: 0.4),
                  AppColors.transparent,
                  AppColors.imageScrim.withValues(alpha: 0.7),
                ],
                stops: const <double>[0, 0.45, 1],
              ),
            ),
          ),
          Positioned(
            top: AppTheme.spaceMd,
            right: AppTheme.spaceMd,
            child: SizedBox(
              width: 38,
              height: 38,
              child: IconButton(
                onPressed: () => Get.back<void>(),
                tooltip: 'Close meal details',
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.imageScrim.withValues(alpha: 0.68),
                  foregroundColor: AppColors.onPrimary,
                  side: BorderSide(
                    color: AppColors.onPrimary.withValues(alpha: 0.14),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ),
          ),
          if (meal.imageSource != null)
            Positioned(
              left: AppTheme.spaceLg,
              bottom: AppTheme.spaceLg,
              child: NutriPill(
                label: meal.imageSource == MealImageSource.camera
                    ? 'Camera photo'
                    : 'Gallery photo',
                icon: meal.imageSource == MealImageSource.camera
                    ? Icons.photo_camera_outlined
                    : Icons.photo_library_outlined,
                tone: NutriPillTone.lime,
                dense: true,
              ),
            ),
        ],
      ),
    );
  }
}

/// Confirmed food items, including their matched reference identity.
///
/// Values come from the confirmed meal record. Missing nutrients are shown as
/// unavailable rather than as zero.
class _FoodItemsGroup extends StatelessWidget {
  const _FoodItemsGroup({required this.items});

  final List<MealFoodItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.restaurant_menu_rounded,
              size: 14,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Text(
              'Confirmed foods',
              style: AppTextStyles.titleSmall.copyWith(
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        for (var index = 0; index < items.length; index++) ...<Widget>[
          _FoodItemRow(item: items[index]),
          if (index != items.length - 1)
            const SizedBox(height: AppTheme.spaceXs),
        ],
      ],
    );
  }
}

class _FoodItemRow extends StatelessWidget {
  const _FoodItemRow({required this.item});

  final MealFoodItem item;

  @override
  Widget build(BuildContext context) {
    final details = <String>[
      if (item.quantity != null && item.unit != null)
        '${_formatNumber(item.quantity!)} ${item.unit!}',
      if (item.grams != null) '${_formatNumber(item.grams!)} g',
      if (item.calories != null) '${item.calories} kcal',
      if (item.isPortionEstimated) 'portion estimated',
    ];
    final matchedName = item.matchedName;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.displayName,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 11.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (item.isMatched)
                const NutriPill(
                  label: 'USDA',
                  tone: NutriPillTone.success,
                  dense: true,
                ),
            ],
          ),
          if (matchedName != null &&
              matchedName.toLowerCase() !=
                  item.displayName.toLowerCase()) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              matchedName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ],
          if (details.isNotEmpty) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              details.join(' · '),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatNumber(double value) {
    final rounded = value.roundToDouble();
    return rounded == value
        ? rounded.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}

class _DetailGroup extends StatelessWidget {
  const _DetailGroup({
    required this.title,
    required this.values,
    required this.icon,
  });

  final String title;
  final List<String> values;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              title,
              style: AppTextStyles.titleSmall.copyWith(
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Wrap(
          spacing: AppTheme.spaceSm,
          runSpacing: AppTheme.spaceSm,
          children: <Widget>[
            for (final value in values)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width - 80,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.2,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
