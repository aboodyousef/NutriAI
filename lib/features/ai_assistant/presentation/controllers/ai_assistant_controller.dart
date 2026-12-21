import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_text_styles.dart';
import 'package:nutriai/features/ai_assistant/domain/entities/ai_chat_message.dart';
import 'package:nutriai/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';

/// Presentation state for the AI Nutrition Assistant.
///
/// The controller owns the conversation turns and the honest connection state
/// of the assistant. No AI provider is connected yet, so sending a turn only
/// records the user message and surfaces a clear "not configured" state; no
/// assistant response is ever fabricated.
class AiAssistantController extends GetxController {
  AiAssistantController({required AiAssistantRepository repository})
    : _repository = repository;

  final AiAssistantRepository _repository;

  final TextEditingController messageController = TextEditingController();

  final RxList<AiChatMessage> messages = <AiChatMessage>[].obs;
  final RxnString assistantNotice = RxnString();
  final RxBool isSending = false.obs;
  final RxBool isAssistantAvailable = false.obs;

  bool _isClosed = false;

  /// General questions offered to new users before the conversation starts.
  static const List<String> suggestedQuestions = <String>[
    'How can I build a balanced meal?',
    'What are good sources of protein?',
    'How can I stay hydrated?',
    'Explain the nutrients in my meal.',
  ];

  /// Shown when the user sends a turn while no AI provider is connected.
  static const String aiNotConfiguredNotice =
      'AI connection is not configured yet. Your question has been received.';

  /// Label for the connection status indicator.
  ///
  /// The assistant is never reported as online while no provider is
  /// connected, so the default state stays honest.
  String get connectionStatusLabel =>
      isAssistantAvailable.value ? 'AI Assistant Online' : 'AI Not Connected';

  @override
  void onClose() {
    _isClosed = true;
    messageController.dispose();
    super.onClose();
  }

  /// Sends the current input as a user turn.
  Future<void> sendMessage() async {
    await _send(messageController.text);
  }

  /// Sends a suggested question as a user turn.
  Future<void> sendSuggestion(String question) async {
    await _send(question);
  }

  /// Starts a fresh conversation without losing the rest of the app state.
  void startNewConversation() {
    if (_isClosed) {
      return;
    }

    _resetConversation();
  }

  /// Clears the conversation after the user confirms the action.
  Future<void> clearConversation() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Clear conversation?', style: AppTextStyles.titleMedium),
        content: Text(
          'Your current conversation will be cleared. You can start a new '
          'one at any time.',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
            height: 1.55,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _resetConversation();
    }
  }

  Future<void> _send(String rawText) async {
    final content = rawText.trim();

    if (content.isEmpty || isSending.value || _isClosed) {
      return;
    }

    final userMessage = AiChatMessage(
      role: AiChatRole.user,
      text: content,
      createdAt: DateTime.now(),
    );

    messages.add(userMessage);
    messageController.clear();
    assistantNotice.value = null;
    isSending.value = true;

    try {
      final reply = await _repository.sendMessage(
        userMessage: userMessage,
        conversationHistory: List<AiChatMessage>.of(messages),
      );

      if (_isClosed) {
        return;
      }

      if (reply == null) {
        // No AI provider is configured: keep the user turn, but surface an
        // honest waiting state instead of inventing an assistant answer.
        assistantNotice.value = aiNotConfiguredNotice;
        return;
      }

      messages.add(reply);
    } finally {
      if (!_isClosed) {
        isSending.value = false;
      }
    }
  }

  void _resetConversation() {
    messages.clear();
    assistantNotice.value = null;
    isSending.value = false;
    messageController.clear();
  }
}
