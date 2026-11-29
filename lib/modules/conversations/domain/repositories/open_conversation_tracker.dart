abstract class OpenConversationTracker {
  String? get openConversationToken;

  void markOpen(String conversationToken);

  void markClosed(String conversationToken);
}
