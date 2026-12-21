import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_backdrop.dart';
import 'package:nutriai/shared/widgets/nutri_brand_mark.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/auth/presentation/models/auth_form_mode.dart';
import 'package:nutriai/features/auth/presentation/widgets/auth_form_card.dart';
import 'package:nutriai/features/auth/presentation/widgets/auth_message_banner.dart';
import 'package:nutriai/features/auth/presentation/widgets/auth_mode_switch.dart';

/// Sign-in, registration, and account entry screen for NutriAI.
class AuthView extends GetView<AuthController> {
  const AuthView({super.key});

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
    final canPop = Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: NutriBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontalPadding = constraints.maxWidth >= 600
                        ? AppTheme.spaceXxl
                        : AppTheme.spaceXl;

                    return SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        AppTheme.spaceLg,
                        horizontalPadding,
                        AppTheme.spaceXxl,
                      ),
                      child: Obx(() {
                        final mode = controller.formMode.value;
                        final isSignUp = mode == AuthFormMode.signUp;
                        final isSubmitting = controller.isSubmitting.value;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _AuthTopBar(
                              canPop: canPop,
                              canGoBack: !isSubmitting,
                            ),
                            const SizedBox(height: AppTheme.space3xl),
                            _AuthHero(isSignUp: isSignUp),
                            const SizedBox(height: AppTheme.spaceXl),
                            AuthModeSwitch(
                              mode: mode,
                              enabled: !isSubmitting,
                              onChanged: controller.setFormMode,
                            ),
                            const SizedBox(height: AppTheme.spaceLg),
                            _AuthMessageSlot(
                              error: controller.formError.value,
                              info: controller.formInfo.value,
                            ),
                            AuthFormCard(
                              controller: controller,
                              isSignUp: isSignUp,
                              isSubmitting: isSubmitting,
                            ),
                            const SizedBox(height: AppTheme.spaceLg),
                            TextButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () {
                                      if (canPop) {
                                        Get.back<void>();
                                        return;
                                      }
                                      Get.offAllNamed<void>(AppRoutes.home);
                                    },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                              ),
                              child: const Text('Continue as guest'),
                            ),
                            const SizedBox(height: AppTheme.spaceSm),
                            const _AuthSecurityNote(),
                          ],
                        );
                      }),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthTopBar extends StatelessWidget {
  const _AuthTopBar({required this.canPop, required this.canGoBack});

  final bool canPop;
  final bool canGoBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        if (canPop) ...<Widget>[
          IconButton(
            onPressed: canGoBack ? () => Get.back<void>() : null,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: AppTheme.spaceXs),
        ],
        const NutriBrandMark(size: 38),
        const SizedBox(width: AppTheme.spaceMd),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const NutriWordmark(fontSize: 17),
              const SizedBox(height: 3),
              Text(
                'ACCOUNT ACCESS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.15,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.spaceSm),
        const NutriPill(
          label: 'Secure',
          icon: Icons.shield_outlined,
          tone: NutriPillTone.lime,
          dense: true,
        ),
      ],
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.isSignUp});

  final bool isSignUp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Text(
          'SECURE ACCESS',
          textAlign: TextAlign.center,
          style: AppTextStyles.eyebrow,
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Text(
          isSignUp ? 'Create your account' : 'Welcome back',
          textAlign: TextAlign.center,
          style: AppTextStyles.headlineLarge,
        ),
        const SizedBox(height: AppTheme.spaceMd),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            isSignUp
                ? 'Create an account to secure your NutriAI access. You can '
                      'still personalize your profile afterwards.'
                : 'Sign in to access your NutriAI account. You can keep using '
                      'the app as a guest if you prefer.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthMessageSlot extends StatelessWidget {
  const _AuthMessageSlot({required this.error, required this.info});

  final String? error;
  final String? info;

  @override
  Widget build(BuildContext context) {
    final message = error ?? info;

    if (message == null || message.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spaceLg),
      child: AuthMessageBanner(
        message: message,
        tone: error == null ? AuthMessageTone.info : AuthMessageTone.error,
      ),
    );
  }
}

class _AuthSecurityNote extends StatelessWidget {
  const _AuthSecurityNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.lock_outline_rounded,
          size: 13,
          color: AppColors.textSecondary.withValues(alpha: 0.8),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Authentication is secured by Firebase. NutriAI never stores your '
            'password.',
            textAlign: TextAlign.center,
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
