import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'profile_choice_chip.dart';
import 'profile_section_card.dart';

/// Food allergies & restrictions section of the Profile screen.
///
/// Allergies are self-reported personal choices. NutriAI does not infer or
/// share them, and it does not store or act on them for medical use; they stay
/// separate from the dietary preference selections.
class AllergiesSection extends StatelessWidget {
  const AllergiesSection({
    super.key,
    required this.allergens,
    required this.onToggleAllergen,
    required this.onClearAllergies,
  });

  final List<String> allergens;
  final ValueChanged<String> onToggleAllergen;
  final VoidCallback onClearAllergies;

  @override
  Widget build(BuildContext context) {
    return ProfileSectionCard(
      icon: Icons.health_and_safety_outlined,
      title: 'Food allergies & restrictions',
      subtitle: 'Self-reported. NutriAI never infers or shares allergies.',
      trailing: NutriPill(
        label: allergens.isEmpty
            ? 'None reported'
            : '${allergens.length} reported',
        tone: allergens.isEmpty ? NutriPillTone.neutral : NutriPillTone.warning,
        dense: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _NoAllergiesTile(
            isSelected: allergens.isEmpty,
            onSelected: onClearAllergies,
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: <Widget>[
              for (final allergen in UserProfile.commonAllergens)
                ProfileChoiceChip(
                  label: allergen,
                  isSelected: allergens.contains(allergen),
                  onSelected: () => onToggleAllergen(allergen),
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
                  'Allergy and preference lists are separate. Selecting a '
                  'dietary preference does not declare an allergy. Allergies '
                  'are never inferred or acted on without explicit user input.',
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

class _NoAllergiesTile extends StatelessWidget {
  const _NoAllergiesTile({required this.isSelected, required this.onSelected});

  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final accent = isSelected ? AppColors.success : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'No known allergies',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.success.withValues(alpha: 0.08)
              : AppColors.background.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isSelected
                ? AppColors.success.withValues(alpha: 0.38)
                : AppColors.border.withValues(alpha: 0.65),
          ),
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelected,
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spaceMd),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: accent.withValues(alpha: 0.22)),
                    ),
                    child: Icon(
                      isSelected ? Icons.check_rounded : Icons.shield_outlined,
                      color: accent,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMd),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'No known allergies',
                          style: AppTextStyles.titleSmall.copyWith(
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Clears every selected allergen.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.35,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.success,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
