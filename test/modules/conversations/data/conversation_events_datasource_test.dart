import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/conversation_events_datasource.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';

import 'realtime/realtime_fakes.dart';

final eventBody = jsonEncode({
  'conversationToken': 'conversation-1',
  'message': {
    'token': 'message-1',
    'body': 'Tem vaga?',
    'sender': 'CLIENT',
    'sentAt': '2026-10-12T09:00:00Z',
  },
});

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  late List<FakeStompClient> clients;
  late ConversationEventsDataSource dataSource;
  late List<ConversationRealtimeEvent> received;

  setUp(() async {
    clients = [];
    dataSource = ConversationEventsDataSource(
      webSocketUrl: 'ws://localhost:8080/api/ws',
      accessTokens: AccessTokenSource(
        readAccessToken: () async => 'token-1',
        refreshAccessToken: () async => 'refreshed',
      ),
      reportError: (error, stackTrace) {},
      createStompClient: ({required StompConfig config}) {
        final client = FakeStompClient(config: config);
        clients.add(client);
        return client;
      },
    );
    received = [];
    dataSource.events.listen(received.add);
    dataSource.connection.start();
    await settle();
    clients.last.confirmConnection();
  });

  tearDown(() => dataSource.connection.endSession());

  test('subscribes once to each queue of the user', () {
    expect(clients.single.callbacksByDestination.keys, [
      conversationEventsQueue,
      negotiationChangesQueue,
    ]);
  });

  test('a signal and a reconnection tell that a negotiation changed', () async {
    var changes = 0;
    dataSource.negotiationChanges.listen((_) => changes++);

    clients.single.deliver(negotiationChangesQueue, '{}');
    await settle();
    expect(changes, 1);
    expect(received, isEmpty);

    clients.single.dropSocket();
    dataSource.connection.onForeground();
    await settle();
    clients.last.confirmConnection();
    await settle();
    expect(changes, 2);
  });

  test('turns a conversation event into a received message', () async {
    clients.single.deliver(conversationEventsQueue, eventBody);
    await settle();

    expect(received, hasLength(1));
    final event = received.single as ConversationMessageReceived;
    expect(event.conversationToken, 'conversation-1');
    expect(event.message.token, 'message-1');
    expect(event.message.sender, ConversationParticipant.client);
  });

  test('drops frames that are not conversation events', () async {
    for (final body in [
      '',
      'not json',
      '[]',
      '{"conversationToken":"c"}',
      '{"message":{"token":"m"}}',
      '{"conversationToken":"","message":{"token":"m"}}',
      '{"conversationToken":"c","message":{"token":"m","sender":"ROBOT","sentAt":"2026-10-12T09:00:00Z"}}',
    ]) {
      clients.single.deliver(conversationEventsQueue, body);
    }
    await settle();

    expect(received, isEmpty);
  });

  test('announces a reconnection only after the first connection', () async {
    expect(received, isEmpty);

    clients.single.dropSocket();
    dataSource.connection.onForeground();
    await settle();
    clients.last.confirmConnection();
    await settle();

    expect(received, [const ConversationRealtimeReconnected()]);
    expect(clients.last.callbacksByDestination.keys, [
      conversationEventsQueue,
      negotiationChangesQueue,
    ]);
  });
}
