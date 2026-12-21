import 'package:flutter/material.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/widgets/nutri_brand_mark.dart';
import 'package:nutriai/features/ai_assistant/domain/entities/ai_chat_message.dart';

/// A single chat message bubble.
///
/// User turns use evergreen and assistant turns use the paper surface.
/// Timestamps render only when the message provides
/// one, and multiline text is supported.
class AiChatMessageBubble extends StatelessWidget {
  const AiChatMessageBubble({super.key, required this.message});

  final AiChatMessage message;

  bool get isUser => message.isUser;

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;

    return Semantics(
      label: '${message.role.label}: ${message.text}',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          if (!isUser) ...<Widget>[
            const NutriBrandMark(size: 30, showContainer: false),
            const SizedBox(width: AppTheme.spaceSm),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      isUser ? 'YOU' : 'NUTRIAI',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isUser
                            ? AppColors.textSecondary
                            : AppColors.primary,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceMd,
                      vertical: AppTheme.spaceMd,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isUser ? 18 : 6),
                        topRight: Radius.circular(isUser ? 6 : 18),
                        bottomLeft: const Radius.circular(18),
                        bottomRight: const Radius.circular(18),
                      ),
                      border: isUser
                          ? null
                          : Border.all(
                              color: AppColors.border.withValues(alpha: 0.65),
                            ),
                      boxShadow: isUser
                          ? <BoxShadow>[
                              BoxShadow(
                                color: AppColors.primary.withValues(
                                  alpha: 0.12,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      message.text,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isUser
                            ? AppColors.onPrimary
                            : AppColors.textPrimary,
                        height: 1.5,
                        fontSize: 13.5,
                        fontWeight: isUser ? FontWeight.w500 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (message.createdAt != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        _formatTime(message.createdAt!),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary.withValues(alpha: 0.7),
                          fontSize: 8.5,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: AppTheme.spaceSm),
        ],
      ),
    );
  }

  static String _formatTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}
