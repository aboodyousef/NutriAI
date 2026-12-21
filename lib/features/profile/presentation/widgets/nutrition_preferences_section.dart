import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'profile_choice_chip.dart';
import 'profile_section_card.dart';

/// Nutrition preferences section of the Profile screen.
///
/// Offers neutral focus areas only. Nothing is prescriptive or restrictive.
class NutritionPreferencesSection extends StatelessWidget {
  const NutritionPreferencesSection({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final NutritionFocus selected;
  final ValueChanged<NutritionFocus> onSelected;

  @override
  Widget build(BuildContext context) {
    return ProfileSectionCard(
      icon: Icons.insights_outlined,
      title: 'Nutrition preferences',
      subtitle: 'Focus areas, chosen by you.',
      trailing: const NutriPill(label: 'Optional', dense: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: <Widget>[
              for (final focus in NutritionFocus.values)
                ProfileChoiceChip(
                  label: focus.label,
                  isSelected: focus == selected,
                  onSelected: () => onSelected(focus),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'These focus areas are personal and self-reported. NutriAI '
                  'keeps guidance general and balanced.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
