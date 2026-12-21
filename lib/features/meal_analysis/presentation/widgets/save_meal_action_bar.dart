import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

/// Persistent primary action for the Meal Analysis screen.
///
/// Saving stores the current meal as a pending draft. It never claims that
/// nutrition analysis is available when no real values exist.
class SaveMealActionBar extends StatelessWidget {
  const SaveMealActionBar({
    super.key,
    required this.onSave,
    this.isSaving = false,
    this.isSaved = false,
    this.canSave = true,
    this.actionLabel,
    this.note,
  });

  final VoidCallback onSave;
  final bool isSaving;
  final bool isSaved;
  final bool canSave;
  final String? actionLabel;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final label = isSaving
        ? 'Saving meal...'
        : isSaved
        ? 'Meal saved'
        : actionLabel ?? 'Save Meal';
    final supportingNote = note;

    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTheme.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.spaceXl,
                  AppTheme.spaceMd,
                  AppTheme.spaceXl,
                  AppTheme.spaceMd,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (supportingNote != null) ...<Widget>[
                      Text(
                        supportingNote,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.4,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                    ],
                    ElevatedButton.icon(
                      onPressed: (isSaving || isSaved || !canSave)
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              onSave();
                            },
                      icon: isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : Icon(
                              isSaved
                                  ? Icons.check_rounded
                                  : Icons.bookmark_border_rounded,
                              size: 18,
                            ),
                      label: Text(label),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
