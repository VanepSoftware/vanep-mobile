import 'dart:async';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/modules/conversations/data/dtos/conversation_message_dto.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/realtime_connection_machine.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';

const conversationEventsQueue = '/user/queue/conversation-events';

const negotiationChangesQueue = '/user/queue/negotiation-changes';

class ConversationEventsDataSource {
  ConversationEventsDataSource({
    required String webSocketUrl,
    required AccessTokenSource accessTokens,
    required ReportRealtimeError reportError,
    StompClientFactory createStompClient = StompClient.new,
  }) {
    connection = RealtimeConnectionMachine(
      webSocketUrl: webSocketUrl,
      accessTokens: accessTokens,
      reportError: reportError,
      createStompClient: createStompClient,
      onConnected: subscribeToEvents,
    );
  }

  late final RealtimeConnectionMachine connection;

  final StreamController<ConversationRealtimeEvent> controller =
      StreamController<ConversationRealtimeEvent>.broadcast();

  final StreamController<void> negotiationChangesController =
      StreamController<void>.broadcast();

  Stream<ConversationRealtimeEvent> get events => controller.stream;

  Stream<void> get negotiationChanges => negotiationChangesController.stream;

  void subscribeToEvents(StompClient client, {required bool isReconnection}) {
    client.subscribe(
      destination: conversationEventsQueue,
      callback: emitReceivedEvent,
    );
    client.subscribe(
      destination: negotiationChangesQueue,
      callback: (_) => negotiationChangesController.add(null),
    );
    if (isReconnection) {
      controller.add(const ConversationRealtimeReconnected());
      negotiationChangesController.add(null);
    }
  }

  void emitReceivedEvent(StompFrame frame) {
    final event = tryReadConversationEventFrame(frame.body);
    if (event != null) controller.add(event);
  }
}
