import 'package:stomp_dart_client/stomp_dart_client.dart';

class FakeStompClient implements StompClient {
  FakeStompClient({required this.config, this.deactivateError});

  @override
  final StompConfig config;

  final Object? deactivateError;

  bool activated = false;
  int deactivateCalls = 0;
  final Map<String, StompFrameCallback> callbacksByDestination = {};

  @override
  void activate() => activated = true;

  @override
  void deactivate() {
    deactivateCalls++;
    if (deactivateError != null) throw deactivateError!;
  }

  @override
  StompUnsubscribe subscribe({
    required String destination,
    required StompFrameCallback callback,
    Map<String, String>? headers,
  }) {
    callbacksByDestination[destination] = callback;
    return ({Map<String, String>? unsubscribeHeaders}) {};
  }

  void confirmConnection() =>
      config.onConnect(StompFrame(command: 'CONNECTED'));

  void dropSocket() {
    config.onWebSocketError.call(Exception('socket error'));
    config.onWebSocketDone.call();
  }

  void rejectWithStompError() =>
      config.onStompError.call(StompFrame(command: 'ERROR'));

  void deliver(String destination, String body) {
    callbacksByDestination[destination]!(
      StompFrame(command: 'MESSAGE', body: body),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
