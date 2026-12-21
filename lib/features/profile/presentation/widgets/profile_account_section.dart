import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_icon_tile.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/profile/presentation/widgets/profile_section_card.dart';

/// Account state and sign-in/sign-out actions for the Profile screen.
class ProfileAccountSection extends StatelessWidget {
  const ProfileAccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AuthController>()) {
      return const SizedBox.shrink();
    }

    final controller = Get.find<AuthController>();

    return Obx(() {
      final user = controller.currentUser.value;
      final isSignedIn = user != null;
      final isSigningOut = controller.isSigningOut.value;
      final syncPending = controller.profileSyncPending.value;
      final isSyncingProfile = controller.isSyncingProfile.value;
      final isProfileLoading = controller.isProfileLoading.value;
      final profileError = controller.profileError.value;
      final sessionError = controller.sessionError.value;
      final accountName = controller.displayName;
      final accountEmail = controller.email;
      final isProfileBusy = isProfileLoading || isSyncingProfile;

      return ProfileSectionCard(
        icon: Icons.verified_user_outlined,
        title: 'Account',
        subtitle: isSignedIn
            ? 'Your NutriAI account is connected.'
            : 'Sign in to connect your NutriAI account.',
        trailing: NutriPill(
          label: isSignedIn ? 'Signed in' : 'Guest',
          tone: isSignedIn ? NutriPillTone.success : NutriPillTone.neutral,
          dense: true,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!isSignedIn) ...<Widget>[
              Text(
                'You can keep using NutriAI as a guest. Sign in to secure '
                'your account and prepare your profile for future sync.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppTheme.spaceLg),
              ElevatedButton.icon(
                onPressed: () {
                  controller.clearFormMessages();
                  controller.clearSessionError();
                  Get.toNamed<void>(AppRoutes.auth, preventDuplicates: true);
                },
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text('Sign in or create account'),
              ),
            ] else ...<Widget>[
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.65),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    const NutriIconTile(
                      icon: Icons.alternate_email_rounded,
                      size: 36,
                      iconSize: 16,
                    ),
                    const SizedBox(width: AppTheme.spaceMd),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (accountName != null) ...<Widget>[
                            Text(
                              accountName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.titleSmall.copyWith(
                                fontSize: 13,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            accountEmail ?? 'No email available.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.35,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isProfileLoading && !syncPending) ...<Widget>[
                const SizedBox(height: AppTheme.spaceMd),
                const _AccountNotice(
                  icon: Icons.sync_rounded,
                  color: AppColors.textSecondary,
                  message: 'Loading your account profile...',
                ),
              ],
              if (syncPending) ...<Widget>[
                const SizedBox(height: AppTheme.spaceMd),
                _AccountNotice(
                  icon: Icons.cloud_off_rounded,
                  color: AppColors.warning,
                  message: profileError != null && profileError.isNotEmpty
                      ? profileError
                      : 'Your account profile has not synced yet. Retry below '
                            'or sign in again.',
                ),
                const SizedBox(height: AppTheme.spaceXs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: isProfileBusy || isSigningOut
                        ? null
                        : () {
                            unawaited(controller.retryProfileSync());
                          },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSm,
                      ),
                      textStyle: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: isProfileBusy
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textSecondary,
                            ),
                          )
                        : const Icon(Icons.sync_rounded, size: 16),
                    label: Text(
                      isProfileBusy ? 'Syncing profile...' : 'Retry sync',
                    ),
                  ),
                ),
              ],
              if (sessionError != null && sessionError.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTheme.spaceMd),
                _AccountNotice(
                  icon: Icons.error_outline_rounded,
                  color: AppColors.error,
                  message: sessionError,
                ),
              ],
              const SizedBox(height: AppTheme.spaceLg),
              OutlinedButton.icon(
                onPressed: isSigningOut
                    ? null
                    : () async {
                        final signedOut = await controller.signOut();
                        if (signedOut) {
                          Get.offAllNamed<void>(AppRoutes.auth);
                        }
                      },
                icon: isSigningOut
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : const Icon(Icons.logout_rounded, size: 18),
                label: Text(isSigningOut ? 'Signing out...' : 'Sign out'),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _AccountNotice extends StatelessWidget {
  const _AccountNotice({
    required this.icon,
    required this.color,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
              fontSize: 10.5,
            ),
          ),
        ),
      ],
    );
  }
}
