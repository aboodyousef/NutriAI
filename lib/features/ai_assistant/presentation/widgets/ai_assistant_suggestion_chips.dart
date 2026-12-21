import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

/// Suggested question cards for the AI Nutrition Assistant.
///
/// Tapping a card sends the question as a user turn. While no AI provider is
/// connected, the turn is stored and an honest "not configured" state is shown.
class AiAssistantSuggestionChips extends StatelessWidget {
  const AiAssistantSuggestionChips({
    super.key,
    required this.questions,
    required this.onQuestionSelected,
  });

  final List<String> questions;
  final ValueChanged<String> onQuestionSelected;

  static const List<IconData> _icons = <IconData>[
    Icons.restaurant_menu_rounded,
    Icons.fitness_center_rounded,
    Icons.water_drop_rounded,
    Icons.insights_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 2 : 1;
        final spacing = AppTheme.spaceSm;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[
            for (var index = 0; index < questions.length; index++)
              SizedBox(
                width: width,
                child: _SuggestionCard(
                  icon: _icons[index % _icons.length],
                  question: questions[index],
                  onTap: () => onQuestionSelected(questions[index]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.icon,
    required this.question,
    required this.onTap,
  });

  final IconData icon;
  final String question;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        side: BorderSide(color: AppColors.border.withValues(alpha: 0.65)),
      ),
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.primary.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMd),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(icon, size: 16, color: AppColors.primary),
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Text(
                  question,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.4,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              Icon(
                Icons.arrow_outward_rounded,
                size: 14,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
