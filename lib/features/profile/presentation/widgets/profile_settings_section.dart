import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/profile/presentation/controllers/profile_controller.dart';
import 'profile_choice_chip.dart';
import 'profile_section_card.dart';

/// Settings section of the Profile screen.
///
/// Language and notification preferences are persisted on the account profile.
/// Notification delivery and runtime language switching are not implemented;
/// this section does not claim otherwise.
class ProfileSettingsSection extends StatelessWidget {
  const ProfileSettingsSection({
    super.key,
    required this.languageCode,
    required this.notificationsEnabled,
    required this.onLanguageSelected,
    required this.onNotificationsChanged,
  });

  final String languageCode;
  final bool notificationsEnabled;
  final ValueChanged<String> onLanguageSelected;
  final ValueChanged<bool> onNotificationsChanged;

  @override
  Widget build(BuildContext context) {
    return ProfileSectionCard(
      icon: Icons.settings_outlined,
      title: 'Settings',
      subtitle: 'Saved to your account profile.',
      trailing: const NutriPill(label: 'Saved', dense: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'LANGUAGE',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              height: 1.2,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSm),
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: <Widget>[
              ProfileChoiceChip(
                label: 'English',
                isSelected:
                    languageCode == ProfileController.englishLanguageCode,
                onSelected: () =>
                    onLanguageSelected(ProfileController.englishLanguageCode),
              ),
              ProfileChoiceChip(
                label: 'Arabic',
                isSelected:
                    languageCode == ProfileController.arabicLanguageCode,
                onSelected: () =>
                    onLanguageSelected(ProfileController.arabicLanguageCode),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd),
          _AppearanceRow(),
          const SizedBox(height: AppTheme.spaceSm),
          _NotificationRow(
            isEnabled: notificationsEnabled,
            onChanged: onNotificationsChanged,
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                size: 13,
                color: AppColors.textSecondary.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Language and notification choices are saved to your '
                  'account. Notification delivery and runtime translation are '
                  'not implemented yet.',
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

class _AppearanceRow extends StatelessWidget {
  const _AppearanceRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
      ),
      child: Row(
        children: <Widget>[
          const NutriIconTile(
            icon: Icons.dark_mode_outlined,
            size: 34,
            iconSize: 15,
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Appearance',
                  style: AppTextStyles.titleSmall.copyWith(
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Dark theme is active.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const NutriPill(label: 'Dark', tone: NutriPillTone.lime, dense: true),
        ],
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.isEnabled, required this.onChanged});

  final bool isEnabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
      ),
      child: Row(
        children: <Widget>[
          const NutriIconTile(
            icon: Icons.notifications_none_rounded,
            size: 34,
            iconSize: 15,
          ),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Nutrition tips',
                  style: AppTextStyles.titleSmall.copyWith(
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Local preference only.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: isEnabled, onChanged: onChanged),
        ],
      ),
    );
  }
}
