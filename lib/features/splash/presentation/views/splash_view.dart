import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_backdrop.dart';
import '../../../../shared/widgets/nutri_brand_mark.dart';
import '../controllers/splash_controller.dart';

/// Branded cold-start screen shown before the Welcome Onboarding.
class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 560;
                final markSize = (constraints.biggest.shortestSide * 0.23)
                    .clamp(76.0, 104.0)
                    .toDouble();

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? AppTheme.spaceXl : AppTheme.spaceXxl,
                    AppTheme.spaceLg,
                    compact ? AppTheme.spaceXl : AppTheme.spaceXxl,
                    AppTheme.spaceXl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            'NUTRIAI / 01',
                            style: AppTextStyles.eyebrow.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 9,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppTheme.spaceSm),
                          Text(
                            'YOUR FOOD JOURNAL',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                FadeTransition(
                                  opacity: controller.logoOpacity,
                                  child: ScaleTransition(
                                    scale: controller.logoScale,
                                    child: NutriBrandMark(size: markSize),
                                  ),
                                ),
                                SizedBox(
                                  height: compact
                                      ? AppTheme.spaceXl
                                      : AppTheme.spaceXxl,
                                ),
                                FadeTransition(
                                  opacity: controller.wordmarkOpacity,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      NutriWordmark(
                                        fontSize: compact ? 42 : 50,
                                        color: AppColors.textPrimary,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: AppTheme.spaceMd),
                                      Container(
                                        width: 34,
                                        height: 2,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(
                                            AppTheme.radiusPill,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppTheme.spaceMd),
                                      Text(
                                        'NUTRITION, MADE MORE HUMAN',
                                        textAlign: TextAlign.center,
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 2.1,
                                              height: 1.4,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      FadeTransition(
                        opacity: controller.wordmarkOpacity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                _SignalLabel(label: 'SCAN'),
                                const _SignalDivider(),
                                _SignalLabel(label: 'UNDERSTAND'),
                                const _SignalDivider(),
                                _SignalLabel(label: 'THRIVE'),
                              ],
                            ),
                            const SizedBox(height: AppTheme.spaceMd),
                            Text(
                              'A calmer way to understand your food.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary.withValues(
                                  alpha: 0.85,
                                ),
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SignalLabel extends StatelessWidget {
  const _SignalLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTextStyles.labelSmall.copyWith(
        color: AppColors.textSecondary,
        fontSize: 9,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        height: 1.2,
      ),
    );
  }
}

class _SignalDivider extends StatelessWidget {
  const _SignalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
      color: AppColors.border,
    );
  }
}
