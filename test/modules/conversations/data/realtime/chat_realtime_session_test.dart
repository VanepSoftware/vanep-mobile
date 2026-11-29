import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/chat_realtime_session.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/realtime_connection_machine.dart';

class MockRealtimeConnectionMachine extends Mock
    implements RealtimeConnectionMachine {}

void main() {
  late MockRealtimeConnectionMachine connection;
  late StreamController<bool> foreground;
  late StreamController<bool> reachability;
  late RealtimeConnectionState machineState;
  late ChatRealtimeSession session;

  // The session subscribes in the zone it is built in, so the tests that fake
  // time build it inside fakeAsync.
  void buildSession() {
    foreground = StreamController<bool>.broadcast(sync: true);
    reachability = StreamController<bool>.broadcast(sync: true);
    session = ChatRealtimeSession(
      connection: connection,
      foregroundChanges: foreground.stream,
      reachabilityChanges: reachability.stream,
    );
  }

  setUp(() {
    connection = MockRealtimeConnectionMachine();
    machineState = RealtimeConnectionState.disconnected;
    when(() => connection.state).thenAnswer((_) => machineState);
    buildSession();
  });

  tearDown(() async {
    await session.dispose();
    await foreground.close();
    await reachability.close();
  });

  test(
    'a session that starts in the foreground opens the connection',
    () async {
      await session.onSessionStarted();

      verify(() => connection.start()).called(1);
    },
  );

  test(
    'a session that starts in the background waits for the foreground',
    () async {
      foreground.add(false);

      await session.onSessionStarted();

      verifyNever(() => connection.start());
    },
  );

  test('ending the session ends the connection', () async {
    await session.onSessionStarted();

    await session.onSessionEnding();

    verify(() => connection.endSession()).called(1);
  });

  test('the connection closes only after 30 seconds in the background', () {
    fakeAsync((async) {
      buildSession();
      session.onSessionStarted();
      foreground.add(false);

      async.elapse(const Duration(seconds: 29));
      verifyNever(() => connection.stop());

      async.elapse(const Duration(seconds: 1));
      verify(() => connection.stop()).called(1);
    });
  });

  test('a quick trip out of the app keeps the connection', () {
    fakeAsync((async) {
      buildSession();
      session.onSessionStarted();
      machineState = RealtimeConnectionState.connected;
      foreground.add(false);
      async.elapse(const Duration(seconds: 10));

      foreground.add(true);
      async.elapse(const Duration(minutes: 1));

      verifyNever(() => connection.stop());
      verify(() => connection.onForeground()).called(1);
    });
  });

  test('resuming after the connection was closed connects again', () {
    fakeAsync((async) {
      buildSession();
      session.onSessionStarted();
      foreground.add(false);
      async.elapse(const Duration(seconds: 30));
      machineState = RealtimeConnectionState.disconnected;
      clearInteractions(connection);

      foreground.add(true);

      verify(() => connection.start()).called(1);
    });
  });

  test('resuming without a session does not connect', () {
    foreground.add(false);

    foreground.add(true);

    verifyNever(() => connection.start());
    verifyNever(() => connection.onForeground());
  });

  test('regaining the network retries the connection', () async {
    await session.onSessionStarted();
    reachability.add(false);

    reachability.add(true);

    verify(() => connection.onConnectivityRestored()).called(1);
  });

  test('a network that never dropped triggers nothing', () async {
    await session.onSessionStarted();

    reachability.add(true);

    verifyNever(() => connection.onConnectivityRestored());
  });

  test('regaining the network in the background does not retry', () async {
    await session.onSessionStarted();
    foreground.add(false);
    reachability.add(false);

    reachability.add(true);

    verifyNever(() => connection.onConnectivityRestored());
  });
}
