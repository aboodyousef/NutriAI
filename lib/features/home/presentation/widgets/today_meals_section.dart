import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/shared/widgets/nutri_surface.dart';
import 'package:nutriai/shared/widgets/nutri_section_header.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';

import '../models/meal_slot.dart';

/// Today's meal timeline for the Home dashboard.
///
/// Each slot reflects persisted meals for the current day. Empty slots remain
/// genuine empty states until a meal is saved.
class TodayMealsSection extends StatelessWidget {
  const TodayMealsSection({
    super.key,
    required this.slots,
    required this.meals,
    required this.isLoading,
    required this.onAddMeal,
    required this.onViewMealHistory,
  });

  final List<MealSlot> slots;
  final List<Meal> meals;
  final bool isLoading;
  final ValueChanged<MealSlot> onAddMeal;
  final VoidCallback onViewMealHistory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NutriSectionHeader(
          eyebrow: 'Meals',
          title: 'Today\'s meals',
          subtitle: 'Breakfast, lunch, dinner and snacks.',
          trailing: NutriPill(
            label: isLoading ? 'Loading' : '${meals.length} logged',
            dense: true,
          ),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        NutriSurface(
          padding: const EdgeInsets.all(AppTheme.spaceLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (var index = 0; index < slots.length; index++) ...<Widget>[
                _MealSlotRow(
                  slot: slots[index],
                  meals: meals
                      .where((meal) => meal.mealType == slots[index].period)
                      .toList(),
                  isLoading: isLoading,
                  onAdd: () => onAddMeal(slots[index]),
                ),
                if (index < slots.length - 1)
                  Divider(
                    height: AppTheme.spaceXl,
                    color: AppColors.border.withValues(alpha: 0.5),
                  ),
              ],
              const SizedBox(height: AppTheme.spaceXs),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onViewMealHistory,
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: const Text('View meal history'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MealSlotRow extends StatelessWidget {
  const _MealSlotRow({
    required this.slot,
    required this.meals,
    required this.isLoading,
    required this.onAdd,
  });

  final MealSlot slot;
  final List<Meal> meals;
  final bool isLoading;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final content = isLoading && meals.isEmpty
        ? 'Loading...'
        : meals.isEmpty
        ? slot.emptyLabel
        : meals.map((meal) => meal.displayName).take(2).join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        NutriIconTile(icon: slot.icon, size: 44, iconSize: 19),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppTheme.spaceSm,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      slot.label,
                      style: AppTextStyles.titleSmall.copyWith(
                        fontSize: 15,
                        height: 1.25,
                      ),
                    ),
                    if (meals.isNotEmpty)
                      NutriPill(
                        label: meals.length == 1
                            ? '1 meal'
                            : '${meals.length} meals',
                        tone: NutriPillTone.lime,
                        dense: true,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppTheme.spaceSm),
        OutlinedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('Add'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 38),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            textStyle: AppTextStyles.labelMedium.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
