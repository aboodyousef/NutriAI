import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_brand_mark.dart';
import 'package:nutriai/shared/widgets/nutri_pill.dart';

/// Header of the AI Nutrition Assistant screen.
///
/// Shows the assistant identity and connection status next to the conversation
/// actions. The status never claims the AI is online while no provider is
/// connected.
class AiAssistantHeader extends StatelessWidget {
  const AiAssistantHeader({
    super.key,
    required this.isAssistantAvailable,
    required this.statusLabel,
    required this.onNewConversation,
    required this.onClearConversation,
    this.onBack,
  });

  final bool isAssistantAvailable;
  final String statusLabel;
  final VoidCallback onNewConversation;
  final VoidCallback onClearConversation;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final backAction = onBack;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceLg,
        AppTheme.spaceMd,
        AppTheme.spaceLg,
        AppTheme.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (backAction != null) ...<Widget>[
                SizedBox(
                  width: 42,
                  height: 42,
                  child: IconButton(
                    onPressed: backAction,
                    tooltip: 'Back to Home',
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.textPrimary,
                      side: BorderSide(
                        color: AppColors.border.withValues(alpha: 0.8),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              const NutriBrandMark(size: 44),
              const SizedBox(width: AppTheme.spaceMd),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const NutriWordmark(fontSize: 18),
                    const SizedBox(height: 3),
                    Text(
                      'NUTRITION ASSISTANT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              PopupMenuButton<_AssistantMenuAction>(
                tooltip: 'Conversation actions',
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.textSecondary,
                  size: 22,
                ),
                color: AppColors.surfaceSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                onSelected: (action) {
                  switch (action) {
                    case _AssistantMenuAction.newConversation:
                      onNewConversation();
                      break;
                    case _AssistantMenuAction.clearConversation:
                      onClearConversation();
                      break;
                  }
                },
                itemBuilder: (context) =>
                    <PopupMenuEntry<_AssistantMenuAction>>[
                      PopupMenuItem<_AssistantMenuAction>(
                        value: _AssistantMenuAction.newConversation,
                        child: _MenuRow(
                          icon: Icons.add_comment_outlined,
                          label: 'New conversation',
                        ),
                      ),
                      PopupMenuItem<_AssistantMenuAction>(
                        value: _AssistantMenuAction.clearConversation,
                        child: _MenuRow(
                          icon: Icons.delete_outline_rounded,
                          label: 'Clear conversation',
                        ),
                      ),
                    ],
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceSm),
          Align(
            alignment: Alignment.centerLeft,
            child: NutriPill(
              label: statusLabel,
              tone: isAssistantAvailable
                  ? NutriPillTone.success
                  : NutriPillTone.neutral,
              dense: true,
            ),
          ),
        ],
      ),
    );
  }
}

enum _AssistantMenuAction { newConversation, clearConversation }

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: AppTheme.spaceSm),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textPrimary,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}
