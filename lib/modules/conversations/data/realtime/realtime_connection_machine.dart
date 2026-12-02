import 'dart:async';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/reconnect_delay.dart';

enum RealtimeConnectionState {
  disconnected,
  connecting,
  connected,
  waitingToReconnect,
}

typedef StompClientFactory = StompClient Function({
  required StompConfig config,
});

typedef RealtimeConnected = void Function(
  StompClient client, {
  required bool isReconnection,
});

typedef ReportRealtimeError = void Function(
  Object error,
  StackTrace stackTrace,
);

const realtimeHeartbeat = Duration(seconds: 10);

// A dropped socket is already closed: deactivating its client would send a
// DISCONNECT through it and throw StompBadStateException (VAN-108). So a drop
// only releases the client; stop() is the single path that deactivates, and it
// is guarded.
class RealtimeConnectionMachine {
  RealtimeConnectionMachine({
    required this.webSocketUrl,
    required this.accessTokens,
    required this.reportError,
    required this.onConnected,
    this.createStompClient = StompClient.new,
  });

  final String webSocketUrl;
  final AccessTokenSource accessTokens;
  final ReportRealtimeError reportError;
  final RealtimeConnected onConnected;
  final StompClientFactory createStompClient;

  RealtimeConnectionState state = RealtimeConnectionState.disconnected;
  StompClient? client;
  Timer? reconnectTimer;
  int attemptId = 0;
  int failureCount = 0;
  bool hasConnectedBefore = false;
  bool refreshTokenOnNextAttempt = false;
  bool refreshedInThisStreak = false;

  void start() {
    if (state != RealtimeConnectionState.disconnected) return;
    failureCount = 0;
    unawaited(connect());
  }

  void stop() {
    attemptId++;
    reconnectTimer?.cancel();
    reconnectTimer = null;
    final closing = client;
    client = null;
    state = RealtimeConnectionState.disconnected;
    if (closing == null) return;
    try {
      closing.deactivate();
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace);
    }
  }

  void endSession() {
    stop();
    hasConnectedBefore = false;
    refreshTokenOnNextAttempt = false;
    refreshedInThisStreak = false;
  }

  void onConnectivityRestored() => retryNow();

  void onForeground() => retryNow();

  void retryNow() {
    if (state != RealtimeConnectionState.waitingToReconnect) return;
    reconnectTimer?.cancel();
    reconnectTimer = null;
    unawaited(connect());
  }

  Future<void> connect() async {
    state = RealtimeConnectionState.connecting;
    final attempt = ++attemptId;
    final refresh = refreshTokenOnNextAttempt;
    refreshTokenOnNextAttempt = false;
    if (refresh) refreshedInThisStreak = true;
    final token = refresh
        ? await accessTokens.refreshAccessToken()
        : await accessTokens.readAccessToken();
    if (attempt != attemptId) return;
    final attemptClient = createStompClient(
      config: StompConfig(
        url: webSocketUrl,
        reconnectDelay: Duration.zero,
        heartbeatIncoming: realtimeHeartbeat,
        heartbeatOutgoing: realtimeHeartbeat,
        webSocketConnectHeaders: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
        onConnect: (_) => handleConnected(attempt),
        onWebSocketError: (_) => handleDrop(attempt),
        onWebSocketDone: () => handleDrop(attempt),
        onStompError: (_) => handleDrop(attempt),
      ),
    );
    client = attemptClient;
    attemptClient.activate();
  }

  void handleConnected(int attempt) {
    final connectedClient = client;
    if (attempt != attemptId ||
        state != RealtimeConnectionState.connecting ||
        connectedClient == null) {
      return;
    }
    state = RealtimeConnectionState.connected;
    failureCount = 0;
    refreshedInThisStreak = false;
    final isReconnection = hasConnectedBefore;
    hasConnectedBefore = true;
    onConnected(connectedClient, isReconnection: isReconnection);
  }

  void handleDrop(int attempt) {
    final wasConnected = state == RealtimeConnectionState.connected;
    final isLive = wasConnected || state == RealtimeConnectionState.connecting;
    if (attempt != attemptId || !isLive) return;
    client = null;
    if (!wasConnected && !refreshedInThisStreak) {
      refreshTokenOnNextAttempt = true;
    }
    failureCount++;
    state = RealtimeConnectionState.waitingToReconnect;
    reconnectTimer = Timer(
      reconnectDelayFor(failureCount - 1),
      () => unawaited(connect()),
    );
  }
}
