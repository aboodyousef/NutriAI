import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_brand_mark.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';

/// Friendly welcome introduction shown before the first conversation turn.
class AiAssistantWelcome extends StatelessWidget {
  const AiAssistantWelcome({
    super.key,
    this.isAssistantAvailable = false,
    this.statusLabel = 'AI Not Connected',
  });

  final bool isAssistantAvailable;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const NutriBrandMark(size: 86),
        const SizedBox(height: AppTheme.spaceXl),
        NutriPill(
          label: statusLabel,
          tone: isAssistantAvailable
              ? NutriPillTone.success
              : NutriPillTone.neutral,
          dense: true,
        ),
        const SizedBox(height: AppTheme.spaceLg),
        Text(
          'Your nutrition,\ndecoded.',
          textAlign: TextAlign.center,
          style: AppTextStyles.displaySmall.copyWith(
            fontSize: 34,
            height: 1.02,
            letterSpacing: -1.1,
          ),
        ),
        const SizedBox(height: AppTheme.spaceMd),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Text(
            isAssistantAvailable
                ? 'Ask about meals, nutrients, and everyday balance.'
                : 'Ask about meals, nutrients, and everyday balance. The '
                      'assistant is not connected to an AI provider yet, so '
                      'replies are unavailable.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spaceXl),
        const _CapabilityRow(),
      ],
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppTheme.spaceSm,
      runSpacing: AppTheme.spaceSm,
      children: const <Widget>[
        _Capability(
          icon: Icons.restaurant_menu_rounded,
          label: 'Meal questions',
        ),
        _Capability(icon: Icons.insights_rounded, label: 'Nutrient context'),
        _Capability(
          icon: Icons.self_improvement_rounded,
          label: 'Daily habits',
        ),
      ],
    );
  }
}

class _Capability extends StatelessWidget {
  const _Capability({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 9.5,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
