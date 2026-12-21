import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/widgets/nutri_backdrop.dart';
import 'package:nutriai/shared/widgets/nutri_bottom_navigation.dart';
import 'package:nutriai/shared/widgets/nutri_reveal.dart';
import 'package:nutriai/features/profile/presentation/controllers/profile_controller.dart';
import 'package:nutriai/features/profile/presentation/widgets/activity_level_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/allergies_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/daily_targets_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/dietary_preferences_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/nutrition_preferences_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/personal_information_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/profile_account_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/profile_header.dart';
import 'package:nutriai/features/profile/presentation/widgets/profile_settings_section.dart';
import 'package:nutriai/features/profile/presentation/widgets/profile_sync_notice.dart';

/// Profile & Personalization screen for NutriAI.
///
/// The screen is scrollable and presents the profile header, personal
/// information, dietary preferences, activity, optional daily targets,
/// allergies & restrictions, nutrition preferences and settings. No user
/// identity is fabricated. Preferences are loaded from and saved to the
/// authenticated user's Firestore profile document.
class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  static const SystemUiOverlayStyle _overlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: AppColors.transparent,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: NutriBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.maxContentWidth,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontalPadding = constraints.maxWidth >= 600
                        ? AppTheme.spaceXxl
                        : AppTheme.spaceXl;

                    return Obx(() {
                      final profile = controller.currentProfile;

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          AppTheme.spaceLg,
                          horizontalPadding,
                          AppTheme.spaceXxl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            NutriReveal(
                              child: ProfileHeader(
                                name: controller.displayName,
                                email: controller.email,
                                avatarInitial: controller.avatarInitial,
                                canEditName: controller.isSignedIn,
                                onBack: () =>
                                    Get.offNamed<void>(AppRoutes.home),
                                onSaveName: controller.updateDisplayName,
                              ),
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            const ProfileAccountSection(),
                            const SizedBox(height: AppTheme.spaceMd),
                            ProfileSyncNotice(
                              isLoading: controller.isLoading.value,
                              isSaving: controller.isSaving.value,
                              errorMessage: controller.errorMessage.value,
                              onRetry: controller.retryPreferences,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            PersonalInformationSection(
                              profile: profile,
                              displayName: controller.displayName,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            DietaryPreferencesSection(
                              selected: profile.dietaryPattern,
                              onSelected: controller.selectDietaryPattern,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            NutritionPreferencesSection(
                              selected: profile.nutritionFocus,
                              onSelected: controller.selectNutritionFocus,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            ActivityLevelSection(
                              selected: profile.activityLevel,
                              onSelected: controller.selectActivityLevel,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            DailyTargetsSection(
                              targets: profile.dailyTargets,
                              onSaveTargets:
                                  controller.setDailyNutritionTargets,
                              onClearTargets:
                                  controller.clearDailyNutritionTargets,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            AllergiesSection(
                              allergens: profile.allergens,
                              onToggleAllergen: controller.toggleAllergen,
                              onClearAllergies: controller.setNoKnownAllergies,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            ProfileSettingsSection(
                              languageCode: controller.language.value,
                              notificationsEnabled:
                                  controller.notificationsEnabled.value,
                              onLanguageSelected: controller.selectLanguage,
                              onNotificationsChanged:
                                  controller.setNotificationsEnabled,
                            ),
                            const SizedBox(height: AppTheme.spaceXl),
                            const _ProfileFooterNote(),
                          ],
                        ),
                      );
                    });
                  },
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: const NutriBottomNavigation(selectedIndex: 4),
      ),
    );
  }
}

class _ProfileFooterNote extends StatelessWidget {
  const _ProfileFooterNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.lock_outline_rounded,
          size: 14,
          color: AppColors.textSecondary.withValues(alpha: 0.8),
        ),
        const SizedBox(width: AppTheme.spaceSm),
        Expanded(
          child: Text(
            'Your account profile and preferences are stored in Firebase for '
            'the signed-in account. Language selection is saved, while '
            'translation and notification delivery are not implemented yet.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary.withValues(alpha: 0.8),
              height: 1.45,
              fontSize: 10.5,
            ),
          ),
        ),
      ],
    );
  }
}
