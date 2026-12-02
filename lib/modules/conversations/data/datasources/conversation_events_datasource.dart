import 'dart:async';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/modules/conversations/data/dtos/conversation_message_dto.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/realtime_connection_machine.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';

const conversationEventsQueue = '/user/queue/conversation-events';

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

  Stream<ConversationRealtimeEvent> get events => controller.stream;

  void subscribeToEvents(StompClient client, {required bool isReconnection}) {
    client.subscribe(
      destination: conversationEventsQueue,
      callback: emitReceivedEvent,
    );
    if (isReconnection) controller.add(const ConversationRealtimeReconnected());
  }

  void emitReceivedEvent(StompFrame frame) {
    final event = tryReadConversationEventFrame(frame.body);
    if (event != null) controller.add(event);
  }
}
