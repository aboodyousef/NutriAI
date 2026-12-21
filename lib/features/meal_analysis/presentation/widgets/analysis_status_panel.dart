import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_text_styles.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/nutri_pill.dart';
import '../../../../shared/widgets/nutri_surface.dart';

/// Honest status panel for the meal analysis pipeline.
///
/// The panel reports the exact state available in this build. It never implies
/// that nutrition is confirmed before the user reviews the identified items.
class AnalysisStatusPanel extends StatelessWidget {
  const AnalysisStatusPanel({
    super.key,
    required this.hasPhoto,
    required this.hasAnalysis,
    this.isProcessing = false,
    this.isConfirmed = false,
    this.errorMessage,
  });

  final bool hasPhoto;
  final bool hasAnalysis;
  final bool isProcessing;
  final bool isConfirmed;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final error = errorMessage?.trim();
    final hasError =
        !hasAnalysis && !isProcessing && error != null && error.isNotEmpty;
    final isReviewing = hasAnalysis && !isConfirmed;
    final title = isProcessing
        ? 'Analyzing your meal'
        : isConfirmed
        ? 'Ready to save'
        : isReviewing
        ? 'Review required'
        : hasError
        ? 'Analysis failed'
        : 'Analysis not available';
    final message = isProcessing
        ? 'Validating the photo, uploading it securely, identifying foods, and '
              'matching USDA reference records.'
        : isConfirmed
        ? 'The identified foods and portions are confirmed. Save to add '
              'this meal to your history with its reference-backed estimate.'
        : isReviewing
        ? 'Check each recognized food, correct portions, and choose a '
              'USDA match before confirming.'
        : hasError
        ? '$error No nutrition values were saved.'
        : 'The photo is ready, but analysis has not produced '
              'reviewable food items yet.';
    final accent = isConfirmed
        ? AppColors.success
        : hasError
        ? AppColors.error
        : AppColors.primary;
    final icon = isConfirmed
        ? Icons.check_circle_outline_rounded
        : hasError
        ? Icons.error_outline_rounded
        : isProcessing
        ? Icons.auto_awesome_rounded
        : Icons.fact_check_outlined;
    final pillLabel = isConfirmed
        ? 'Confirmed'
        : isProcessing
        ? 'Working'
        : isReviewing
        ? 'Review'
        : hasError
        ? 'Error'
        : 'Waiting';
    final pillTone = isConfirmed
        ? NutriPillTone.success
        : hasError
        ? NutriPillTone.error
        : NutriPillTone.warning;

    return NutriSurface(
      tone: NutriSurfaceTone.accent,
      padding: const EdgeInsets.all(AppTheme.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: accent.withValues(alpha: 0.22)),
                ),
                child: Icon(icon, color: accent, size: 21),
              ),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            title,
                            style: AppTextStyles.titleSmall.copyWith(
                              fontSize: 14,
                              height: 1.25,
                            ),
                          ),
                        ),
                        NutriPill(
                          label: pillLabel,
                          tone: pillTone,
                          dense: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spaceXs),
                    Text(
                      message,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceLg),
          _AnalysisSteps(
            hasPhoto: hasPhoto,
            hasAnalysis: hasAnalysis,
            isConfirmed: isConfirmed,
          ),
        ],
      ),
    );
  }
}

class _AnalysisSteps extends StatelessWidget {
  const _AnalysisSteps({
    required this.hasPhoto,
    required this.hasAnalysis,
    required this.isConfirmed,
  });

  final bool hasPhoto;
  final bool hasAnalysis;
  final bool isConfirmed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _Step(
            icon: Icons.photo_camera_outlined,
            label: 'Photo',
            isComplete: hasPhoto,
          ),
        ),
        const _StepLine(),
        Expanded(
          child: _Step(
            icon: Icons.auto_awesome_outlined,
            label: 'AI + USDA',
            isComplete: hasAnalysis,
          ),
        ),
        const _StepLine(),
        Expanded(
          child: _Step(
            icon: Icons.fact_check_outlined,
            label: 'Review',
            isComplete: isConfirmed,
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.label,
    required this.isComplete,
  });

  final IconData icon;
  final String label;
  final bool isComplete;

  @override
  Widget build(BuildContext context) {
    final color = isComplete ? AppColors.primary : AppColors.textSecondary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: AppColors.border.withValues(alpha: 0.7),
    );
  }
}
