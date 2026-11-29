import 'package:vanep_mobile/modules/conversations/domain/repositories/open_conversation_tracker.dart';

class InMemoryOpenConversationTracker implements OpenConversationTracker {
  @override
  String? openConversationToken;

  @override
  void markOpen(String conversationToken) {
    openConversationToken = conversationToken;
  }

  // A page that opens the same conversation again marks it before the old page
  // is disposed; only the page that still owns the mark may clear it.
  @override
  void markClosed(String conversationToken) {
    if (openConversationToken == conversationToken) {
      openConversationToken = null;
    }
  }
}
