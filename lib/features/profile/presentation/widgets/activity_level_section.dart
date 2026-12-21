import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'profile_choice_chip.dart';
import 'profile_section_card.dart';

/// Activity level section of the Profile screen.
class ActivityLevelSection extends StatelessWidget {
  const ActivityLevelSection({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ActivityLevel selected;
  final ValueChanged<ActivityLevel> onSelected;

  @override
  Widget build(BuildContext context) {
    return ProfileSectionCard(
      icon: Icons.directions_run_rounded,
      title: 'Activity level',
      subtitle: 'A self-reported rhythm for your typical week.',
      trailing: NutriPill(
        label: selected.label,
        tone: selected == ActivityLevel.notSpecified
            ? NutriPillTone.neutral
            : NutriPillTone.lime,
        dense: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: <Widget>[
              for (final level in ActivityLevel.values)
                ProfileChoiceChip(
                  label: level.label,
                  isSelected: selected == level,
                  onSelected: () => onSelected(level),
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
                  'Activity level is used only to personalize your experience. '
                  'It is not a medical assessment or a calorie prescription.',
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
