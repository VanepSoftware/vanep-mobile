import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/in_memory_open_conversation_tracker.dart';

void main() {
  late InMemoryOpenConversationTracker tracker;

  setUp(() => tracker = InMemoryOpenConversationTracker());

  test('no conversation is open at first', () {
    expect(tracker.openConversationToken, isNull);
  });

  test('marks and clears the open conversation', () {
    tracker.markOpen('conversation-1');
    expect(tracker.openConversationToken, 'conversation-1');

    tracker.markClosed('conversation-1');
    expect(tracker.openConversationToken, isNull);
  });

  test('a page being replaced does not clear the page that replaced it', () {
    tracker.markOpen('conversation-1');
    tracker.markOpen('conversation-1');

    tracker.markClosed('conversation-1');
    expect(tracker.openConversationToken, isNull);

    tracker.markOpen('conversation-2');
    tracker.markClosed('conversation-1');
    expect(tracker.openConversationToken, 'conversation-2');
  });
}
