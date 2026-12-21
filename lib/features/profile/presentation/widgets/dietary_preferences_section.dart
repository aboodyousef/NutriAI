import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'profile_choice_chip.dart';
import 'profile_section_card.dart';

/// Dietary preferences section of the Profile screen.
///
/// Offers neutral personal choices only. Nothing is imposed and no medical
/// recommendation is produced here.
class DietaryPreferencesSection extends StatelessWidget {
  const DietaryPreferencesSection({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final DietaryPattern selected;
  final ValueChanged<DietaryPattern> onSelected;

  @override
  Widget build(BuildContext context) {
    return ProfileSectionCard(
      icon: Icons.restaurant_outlined,
      title: 'Dietary preferences',
      subtitle: 'Personal choices, never medical recommendations.',
      trailing: const NutriPill(label: 'Optional', dense: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: <Widget>[
              for (final pattern in DietaryPattern.values)
                ProfileChoiceChip(
                  label: pattern.label,
                  isSelected: pattern == selected,
                  onSelected: () => onSelected(pattern),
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
                  'These preferences are personal and self-reported. NutriAI '
                  'uses them to tailor general guidance only.',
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
