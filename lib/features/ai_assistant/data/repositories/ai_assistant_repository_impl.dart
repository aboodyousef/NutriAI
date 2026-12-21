import 'package:nutriai/features/ai_assistant/domain/entities/ai_chat_message.dart';
import 'package:nutriai/features/ai_assistant/domain/repositories/ai_assistant_repository.dart';

/// Placeholder repository for the future AI Nutrition Assistant provider.
///
/// No remote or on-device assistant provider is connected in this build, so
/// this implementation deliberately returns `null`. The chat presentation layer
/// turns that into an explicit "connection not configured" state instead of
/// showing invented assistant answers.
class AiAssistantRepositoryImpl implements AiAssistantRepository {
  const AiAssistantRepositoryImpl();

  @override
  Future<AiChatMessage?> sendMessage({
    required AiChatMessage userMessage,
    required List<AiChatMessage> conversationHistory,
  }) async => null;
}
