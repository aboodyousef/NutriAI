import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/widgets/nutri_backdrop.dart';
import 'package:nutriai/shared/widgets/nutri_bottom_navigation.dart';
import 'package:nutriai/shared/widgets/nutri_reveal.dart';
import 'package:nutriai/features/ai_assistant/presentation/controllers/ai_assistant_controller.dart';
import 'package:nutriai/features/ai_assistant/presentation/widgets/ai_assistant_connection_notice.dart';
import 'package:nutriai/features/ai_assistant/presentation/widgets/ai_assistant_header.dart';
import 'package:nutriai/features/ai_assistant/presentation/widgets/ai_assistant_suggestion_chips.dart';
import 'package:nutriai/features/ai_assistant/presentation/widgets/ai_assistant_welcome.dart';
import 'package:nutriai/features/ai_assistant/presentation/widgets/ai_chat_message_bubble.dart';
import 'package:nutriai/features/ai_assistant/presentation/widgets/ai_chat_message_input.dart';
import 'package:nutriai/features/ai_assistant/domain/entities/ai_chat_message.dart';

/// AI Nutrition Assistant screen for NutriAI.
///
/// The screen renders the conversation turns from the controller. While the
/// conversation is empty it shows the welcome area with suggested questions;
/// once the user sends a turn it shows the message flow, including an honest
/// "connection not configured" notice while no AI provider exists.
class AiAssistantView extends GetView<AiAssistantController> {
  const AiAssistantView({super.key});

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
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Obx(
                      () => AiAssistantHeader(
                        isAssistantAvailable:
                            controller.isAssistantAvailable.value,
                        statusLabel: controller.connectionStatusLabel,
                        onNewConversation: controller.startNewConversation,
                        onClearConversation: controller.clearConversation,
                        onBack: () => Get.offNamed<void>(AppRoutes.home),
                      ),
                    ),
                    Expanded(
                      child: Obx(() {
                        final turns = controller.messages.toList(
                          growable: false,
                        );

                        if (turns.isEmpty) {
                          return NutriReveal(
                            child: _AiAssistantWelcomeArea(
                              isAssistantAvailable:
                                  controller.isAssistantAvailable.value,
                              statusLabel: controller.connectionStatusLabel,
                              onSuggestionSelected: controller.sendSuggestion,
                            ),
                          );
                        }

                        return _ConversationList(
                          messages: turns,
                          noticeText: controller.assistantNotice.value,
                          isSending: controller.isSending.value,
                        );
                      }),
                    ),
                    Obx(
                      () => AiChatMessageInput(
                        controller: controller.messageController,
                        isSending: controller.isSending.value,
                        onSend: controller.sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: const NutriBottomNavigation(selectedIndex: 3),
      ),
    );
  }
}

class _AiAssistantWelcomeArea extends StatelessWidget {
  const _AiAssistantWelcomeArea({
    required this.isAssistantAvailable,
    required this.statusLabel,
    required this.onSuggestionSelected,
  });

  final bool isAssistantAvailable;
  final String statusLabel;
  final ValueChanged<String> onSuggestionSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppTheme.spaceXl,
            AppTheme.spaceMd,
            AppTheme.spaceXl,
            AppTheme.spaceXl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight > AppTheme.spaceXxl
                  ? constraints.maxHeight - AppTheme.spaceXxl
                  : 0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                AiAssistantWelcome(
                  isAssistantAvailable: isAssistantAvailable,
                  statusLabel: statusLabel,
                ),
                const SizedBox(height: AppTheme.spaceXl),
                Text(
                  'TRY ASKING',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.eyebrow.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: AppTheme.spaceMd),
                AiAssistantSuggestionChips(
                  questions: AiAssistantController.suggestedQuestions,
                  onQuestionSelected: onSuggestionSelected,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConversationList extends StatefulWidget {
  const _ConversationList({
    required this.messages,
    required this.noticeText,
    required this.isSending,
  });

  final List<AiChatMessage> messages;
  final String? noticeText;
  final bool isSending;

  @override
  State<_ConversationList> createState() => _ConversationListState();
}

class _ConversationListState extends State<_ConversationList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollToBottom();
  }

  @override
  void didUpdateWidget(covariant _ConversationList oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.messages.length != widget.messages.length ||
        oldWidget.noticeText != widget.noticeText ||
        oldWidget.isSending != widget.isSending) {
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.noticeText;

    return ListView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceLg,
        AppTheme.spaceMd,
        AppTheme.spaceLg,
        AppTheme.spaceLg,
      ),
      children: <Widget>[
        const _ConversationDate(),
        const SizedBox(height: AppTheme.spaceLg),
        for (final message in widget.messages) ...<Widget>[
          AiChatMessageBubble(message: message),
          const SizedBox(height: AppTheme.spaceMd),
        ],
        if (notice != null && notice.isNotEmpty) ...<Widget>[
          const AiAssistantConnectionNotice(),
          const SizedBox(height: AppTheme.spaceMd),
        ],
        if (widget.isSending) const _ThinkingBubble(),
      ],
    );
  }
}

class _ConversationDate extends StatelessWidget {
  const _ConversationDate();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Divider(color: AppColors.border.withValues(alpha: 0.45)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
          child: Text(
            'TODAY',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
              height: 1.2,
            ),
          ),
        ),
        Expanded(
          child: Divider(color: AppColors.border.withValues(alpha: 0.45)),
        ),
      ],
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.primary,
            size: 15,
          ),
        ),
        const SizedBox(width: AppTheme.spaceSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd,
            vertical: AppTheme.spaceSm,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(6),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 1.8),
              ),
              const SizedBox(width: AppTheme.spaceSm),
              Text(
                'Checking connection...',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.3,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
