import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

/// Multiline chat message composer with a reactive send button.
class AiChatMessageInput extends StatelessWidget {
  const AiChatMessageInput({
    super.key,
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final canSend = value.text.trim().isNotEmpty && !isSending;

        return Container(
          margin: const EdgeInsets.fromLTRB(
            AppTheme.spaceLg,
            AppTheme.spaceSm,
            AppTheme.spaceLg,
            AppTheme.spaceMd,
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.spaceSm,
            4,
            AppTheme.spaceSm,
            4,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8, right: 2),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: AppColors.primary.withValues(alpha: 0.78),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  enabled: !isSending,
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  onSubmitted: (_) {
                    if (canSend) {
                      onSend();
                    }
                  },
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Ask about your nutrition...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary.withValues(alpha: 0.85),
                      height: 1.45,
                    ),
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceSm,
                      vertical: AppTheme.spaceMd,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _SendButton(
                isSending: isSending,
                canSend: canSend,
                onSend: onSend,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.isSending,
    required this.canSend,
    required this.onSend,
  });

  final bool isSending;
  final bool canSend;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final enabled = canSend && !isSending;

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Send message',
      onTap: enabled
          ? () {
              unawaited(HapticFeedback.selectionClick());
              onSend();
            }
          : null,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isSending || enabled
              ? AppColors.primary
              : AppColors.surfaceSecondary,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSending || enabled
                ? AppColors.primary
                : AppColors.border.withValues(alpha: 0.8),
          ),
        ),
        child: Material(
          color: AppColors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onSend : null,
            customBorder: const CircleBorder(),
            splashColor: AppColors.onPrimary.withValues(alpha: 0.1),
            child: Center(
              child: isSending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Icon(
                      Icons.arrow_upward_rounded,
                      size: 19,
                      color: enabled
                          ? AppColors.onPrimary
                          : AppColors.textSecondary,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
