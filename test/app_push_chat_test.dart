import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/domain/failures/conversation_failure.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_my_conversations.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

import 'core/ui/localized_harness.dart';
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

  testWidgets('a chat replaced while its name is looked up does not open', (
    tester,
  ) async {
    final lookup = Completer<Result<ConversationFailure, List<Conversation>>>();
    when(listMyConversations.call).thenAnswer((_) => lookup.future);
    getIt.registerSingleton<ListMyConversations>(listMyConversations);
    addTearDown(getIt.reset);
    var isReplaced = false;
    await tester.pumpWidget(
      localizedHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openPushChatTarget(
              context,
              const ChatPushTarget(
                conversationToken: 'conversation-1',
                counterpartName: '',
              ),
              viewerSide: ConversationParticipant.client,
              isReplaced: () => isReplaced,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));

    isReplaced = true;
    lookup.complete(const Ok([testConversation]));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Abrir'), findsOneWidget);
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
