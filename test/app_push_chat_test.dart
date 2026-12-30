import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/failures/conversation_failure.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_my_conversations.dart';

import 'modules/conversations/conversations_fixtures.dart';

class MockListMyConversations extends Mock implements ListMyConversations {}

void main() {
  late MockListMyConversations listMyConversations;

  setUp(() => listMyConversations = MockListMyConversations());

  // A chat opened by an App Link has no counterpart name: it comes from here.
  test('finds the conversation of a chat link among the user ones', () async {
    const other = TestConversation(token: 'conversation-2');
    when(listMyConversations.call).thenAnswer(
      (_) async => const Ok<ConversationFailure, List<Conversation>>([
        other,
        testConversation,
      ]),
    );

    expect(
      await findMyConversation(listMyConversations, testConversation.token),
      testConversation,
    );
  });

  test('finds nothing for an unknown conversation or a failure', () async {
    when(listMyConversations.call).thenAnswer(
      (_) async =>
          const Ok<ConversationFailure, List<Conversation>>([testConversation]),
    );
    expect(await findMyConversation(listMyConversations, 'unknown'), isNull);

    when(listMyConversations.call).thenAnswer(
      (_) async => const Err<ConversationFailure, List<Conversation>>(
        ConversationNetworkFailure(),
      ),
    );
    expect(
      await findMyConversation(listMyConversations, testConversation.token),
      isNull,
    );
  });
}
