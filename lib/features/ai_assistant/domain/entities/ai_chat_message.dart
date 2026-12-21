/// The sender of a message in the AI Nutrition Assistant conversation.
enum AiChatRole {
  /// The user turns the question or statement being exchanged.
  user,

  /// The assistant replies from the connected AI provider.
  assistant;

  String get label {
    switch (this) {
      case AiChatRole.user:
        return 'You';
      case AiChatRole.assistant:
        return 'Assistant';
    }
  }
}

/// A single message in the AI Nutrition Assistant conversation.
///
/// The model is intentionally plain so it can carry both user turns and future
/// assistant responses from an AI provider without inventing nutrition fields
/// that do not exist yet. [createdAt] is optional because timestamps are only
/// shown when the source actually provides one.
class AiChatMessage {
  const AiChatMessage({required this.role, required this.text, this.createdAt});

  /// Who produced this message in the conversation.
  final AiChatRole role;

  /// The message content. Multiline is supported.
  final String text;

  /// When the message was exchanged, when available.
  final DateTime? createdAt;

  /// Whether this message was written by the user.
  bool get isUser => role == AiChatRole.user;
}
