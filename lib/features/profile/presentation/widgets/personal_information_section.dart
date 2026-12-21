import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'profile_section_card.dart';

/// Personal information section of the Profile screen.
///
/// Shows the name and the age supplied by the user. Age is only rendered when
/// real data exists, and no identity values are ever fabricated.
class PersonalInformationSection extends StatelessWidget {
  const PersonalInformationSection({
    super.key,
    required this.profile,
    required this.displayName,
  });

  final UserProfile profile;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    final age = profile.age;

    return ProfileSectionCard(
      icon: Icons.badge_outlined,
      title: 'Personal information',
      subtitle: 'Basic details about you. Nothing is required.',
      trailing: const NutriPill(label: 'Optional', dense: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ProfileInfoRow(
            icon: Icons.person_outline_rounded,
            label: 'Name',
            value: displayName.trim().isEmpty ? 'Not set' : displayName,
          ),
          Divider(
            height: AppTheme.spaceXl,
            color: AppColors.border.withValues(alpha: 0.55),
          ),
          _ProfileInfoRow(
            icon: Icons.cake_outlined,
            label: 'Age',
            value: age == null ? 'Not set' : '$age years old',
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
                  'Only details you provide are shown here.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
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

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        NutriIconTile(icon: icon, size: 36, iconSize: 16),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label.toUpperCase(),
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.4,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
