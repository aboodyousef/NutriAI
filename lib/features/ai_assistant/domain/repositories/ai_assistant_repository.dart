import 'package:nutriai/features/ai_assistant/domain/entities/ai_chat_message.dart';

/// Contract for the AI Nutrition Assistant chat.
abstract interface class AiAssistantRepository {
  /// Sends a user turn as part of the ongoing conversation.
  ///
  /// Returns the assistant reply for the turn, or `null` while no AI provider
  /// is configured. The presentation layer treats `null` as unavailable and
  /// never fabricates a reply.
  Future<AiChatMessage?> sendMessage({
    required AiChatMessage userMessage,
    required List<AiChatMessage> conversationHistory,
  });
}
