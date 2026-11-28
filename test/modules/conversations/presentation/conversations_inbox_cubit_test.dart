import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/failures/conversation_failure.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_state.dart';

import '../conversations_fixtures.dart';
import '../conversations_mocks.dart';

const otherConversation = TestConversation(
  token: 'conversation-2',
  clientName: 'Bruno Cliente',
);

void main() {
  late MockListMyConversations listMyConversations;
  late MockWatchConversationEvents watchEvents;
  late StreamController<ConversationRealtimeEvent> realtime;

  ConversationsInboxCubit inboxOf() => ConversationsInboxCubit(
    listMyConversations: listMyConversations,
    watchConversationEvents: watchEvents,
  );

  setUp(() {
    listMyConversations = MockListMyConversations();
    watchEvents = MockWatchConversationEvents();
    realtime = StreamController<ConversationRealtimeEvent>.broadcast();
    when(watchEvents.call).thenAnswer((_) => realtime.stream);
  });

  tearDown(() => realtime.close());

  void stubList(Result<ConversationFailure, List<Conversation>> result) {
    when(listMyConversations.call).thenAnswer((_) async => result);
  }

  test('loads the conversations in the order the API returns', () async {
    stubList(const Ok([otherConversation, testConversation]));
    final cubit = inboxOf();

    await cubit.loadConversations();

    expect(cubit.state.status, ConversationsInboxStatus.ready);
    expect(cubit.state.conversations, [otherConversation, testConversation]);
    await cubit.close();
  });

  test('no conversations is an empty state', () async {
    stubList(const Ok([]));
    final cubit = inboxOf();

    await cubit.loadConversations();

    expect(cubit.state.isEmpty, isTrue);
    await cubit.close();
  });

  test('a failure can be retried', () async {
    stubList(const Err(ConversationNetworkFailure()));
    final cubit = inboxOf();

    await cubit.loadConversations();

    expect(cubit.state.hasLoadFailed, isTrue);
    expect(cubit.state.failure, const ConversationNetworkFailure());

    stubList(const Ok([testConversation]));
    await cubit.loadConversations();

    expect(cubit.state.status, ConversationsInboxStatus.ready);
    expect(cubit.state.failure, isNull);
    await cubit.close();
  });

  test('reloading keeps the list visible instead of a spinner', () async {
    stubList(const Ok([testConversation]));
    final cubit = inboxOf();
    await cubit.loadConversations();
    final states = <ConversationsInboxState>[];
    final subscription = cubit.stream.listen(states.add);

    stubList(const Ok([otherConversation, testConversation]));
    await cubit.loadConversations();
    await pumpEventQueue();

    expect(states.map((state) => state.status), [
      ConversationsInboxStatus.ready,
    ]);
    expect(cubit.state.conversations.first, otherConversation);
    await subscription.cancel();
    await cubit.close();
  });

  test(
    'a message moves its conversation to the top with the new time',
    () async {
      stubList(const Ok([testConversation, otherConversation]));
      final cubit = inboxOf();
      await cubit.loadConversations();

      realtime.add(
        ConversationMessageReceived('conversation-2', testDriverMessage),
      );
      await pumpEventQueue();

      expect(cubit.state.conversations.map((c) => c.token), [
        'conversation-2',
        'conversation-1',
      ]);
      expect(
        cubit.state.conversations.first.lastMessageAt,
        testDriverMessage.sentAt,
      );
      verify(() => listMyConversations()).called(1);
      await cubit.close();
    },
  );

  test('a message of an unknown conversation reloads the list', () async {
    stubList(const Ok([testConversation]));
    final cubit = inboxOf();
    await cubit.loadConversations();
    stubList(const Ok([otherConversation, testConversation]));

    realtime.add(
      ConversationMessageReceived('conversation-2', testDriverMessage),
    );
    await pumpEventQueue();

    expect(cubit.state.conversations.map((c) => c.token), [
      'conversation-2',
      'conversation-1',
    ]);
    await cubit.close();
  });

  test('re-establishing the connection reloads the list', () async {
    stubList(const Ok([testConversation]));
    final cubit = inboxOf();
    await cubit.loadConversations();
    stubList(const Ok([otherConversation, testConversation]));

    realtime.add(const ConversationRealtimeReconnected());
    await pumpEventQueue();

    expect(cubit.state.conversations, hasLength(2));
    await cubit.close();
  });

  test(
    'events are watched once, however many times the list reloads',
    () async {
      stubList(const Ok([testConversation]));
      final cubit = inboxOf();

      await cubit.loadConversations();
      await cubit.loadConversations();

      verify(() => watchEvents()).called(1);
      await cubit.close();
    },
  );

  test('closing stops listening to the events', () async {
    stubList(const Ok([testConversation]));
    final cubit = inboxOf();
    await cubit.loadConversations();

    await cubit.close();

    expect(realtime.hasListener, isFalse);
  });
}
