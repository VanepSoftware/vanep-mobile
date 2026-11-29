import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/realtime_connection_machine.dart';

import 'realtime_fakes.dart';

void main() {
  late List<FakeStompClient> clients;
  late List<bool> connections;
  late List<Object> reportedErrors;
  late List<String> readTokens;
  late int refreshCount;
  late Object? deactivateError;
  late RealtimeConnectionMachine machine;

  setUp(() {
    clients = [];
    connections = [];
    reportedErrors = [];
    readTokens = [];
    refreshCount = 0;
    deactivateError = null;
    machine = RealtimeConnectionMachine(
      webSocketUrl: 'ws://localhost:8080/api/ws',
      accessTokens: AccessTokenSource(
        readAccessToken: () async {
          readTokens.add('current');
          return 'current-token';
        },
        refreshAccessToken: () async {
          refreshCount++;
          return 'refreshed-token';
        },
      ),
      reportError: (error, stackTrace) => reportedErrors.add(error),
      createStompClient: ({required StompConfig config}) {
        final client = FakeStompClient(
          config: config,
          deactivateError: deactivateError,
        );
        clients.add(client);
        return client;
      },
      onConnected: (client, {required isReconnection}) =>
          connections.add(isReconnection),
    );
  });

  void connectFirstClient(FakeAsync async) {
    machine.start();
    async.flushMicrotasks();
    clients.last.confirmConnection();
  }

  test('a drop never deactivates the dead client and waits to reconnect', () {
    fakeAsync((async) {
      connectFirstClient(async);

      clients.last.dropSocket();

      expect(clients.single.deactivateCalls, 0);
      expect(machine.state, RealtimeConnectionState.waitingToReconnect);
      expect(reportedErrors, isEmpty);
    });
  });

  test('error and done of the same drop schedule a single reconnection', () {
    fakeAsync((async) {
      connectFirstClient(async);

      clients.last.dropSocket();
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      expect(clients, hasLength(2));
    });
  });

  test('callbacks of a stale client are ignored', () {
    fakeAsync((async) {
      connectFirstClient(async);
      final stale = clients.last;
      stale.dropSocket();
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      stale.dropSocket();
      stale.confirmConnection();

      expect(clients, hasLength(2));
      expect(machine.state, RealtimeConnectionState.connecting);
    });
  });

  test('stopping a connected machine deactivates the client once', () {
    fakeAsync((async) {
      connectFirstClient(async);

      machine.stop();

      expect(clients.single.deactivateCalls, 1);
      expect(machine.state, RealtimeConnectionState.disconnected);
    });
  });

  test(
    'a failing deactivate is reported as non-fatal and still disconnects',
    () {
      fakeAsync((async) {
        deactivateError = StompBadStateException('closed');
        connectFirstClient(async);

        machine.stop();

        expect(reportedErrors, [isA<StompBadStateException>()]);
        expect(machine.state, RealtimeConnectionState.disconnected);
      });
    },
  );

  test('the waits follow 1, 2, 4, 8, 16 and 30 seconds', () {
    fakeAsync((async) {
      machine.start();
      async.flushMicrotasks();
      final waits = <int>[];
      for (var failure = 0; failure < 6; failure++) {
        final before = clients.length;
        clients.last.dropSocket();
        var seconds = 0;
        while (clients.length == before) {
          async.elapse(const Duration(seconds: 1));
          async.flushMicrotasks();
          seconds++;
        }
        waits.add(seconds);
      }

      expect(waits, [1, 2, 4, 8, 16, 30]);
    });
  });

  test('a successful connection resets the sequence', () {
    fakeAsync((async) {
      machine.start();
      async.flushMicrotasks();
      for (var failure = 0; failure < 3; failure++) {
        clients.last.dropSocket();
        async.elapse(const Duration(seconds: 30));
        async.flushMicrotasks();
      }
      clients.last.confirmConnection();
      final before = clients.length;

      clients.last.dropSocket();
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      expect(clients, hasLength(before + 1));
    });
  });

  test(
    'connectivity restored retries immediately without advancing the wait',
    () {
      fakeAsync((async) {
        machine.start();
        async.flushMicrotasks();
        for (var failure = 0; failure < 3; failure++) {
          clients.last.dropSocket();
          async.elapse(const Duration(seconds: 30));
          async.flushMicrotasks();
        }
        clients.last.dropSocket();
        final before = clients.length;

        machine.onConnectivityRestored();
        async.flushMicrotasks();

        expect(clients, hasLength(before + 1));
        clients.last.dropSocket();
        async.elapse(const Duration(seconds: 15));
        async.flushMicrotasks();
        expect(clients, hasLength(before + 1));
        async.elapse(const Duration(seconds: 1));
        async.flushMicrotasks();
        expect(clients, hasLength(before + 2));
      });
    },
  );

  test('returning to the foreground retries a waiting connection at once', () {
    fakeAsync((async) {
      connectFirstClient(async);
      clients.last.dropSocket();

      machine.onForeground();
      async.flushMicrotasks();

      expect(clients, hasLength(2));
    });
  });

  test(
    'a drop before CONNECTED refreshes the token once per failure streak',
    () {
      fakeAsync((async) {
        machine.start();
        async.flushMicrotasks();
        clients.last.dropSocket();
        async.elapse(const Duration(seconds: 1));
        async.flushMicrotasks();
        expect(refreshCount, 1);
        expect(clients.last.config.webSocketConnectHeaders, {
          'Authorization': 'Bearer refreshed-token',
        });

        clients.last.dropSocket();
        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();

        expect(refreshCount, 1);
        expect(clients.last.config.webSocketConnectHeaders, {
          'Authorization': 'Bearer current-token',
        });
      });
    },
  );

  test('a stomp ERROR frame is treated as a drop', () {
    fakeAsync((async) {
      connectFirstClient(async);

      clients.last.rejectWithStompError();

      expect(machine.state, RealtimeConnectionState.waitingToReconnect);
      expect(clients.single.deactivateCalls, 0);
    });
  });

  test('the client asks for 10-second heartbeats in both directions', () {
    fakeAsync((async) {
      machine.start();
      async.flushMicrotasks();

      final config = clients.single.config;
      expect(config.heartbeatIncoming, const Duration(seconds: 10));
      expect(config.heartbeatOutgoing, const Duration(seconds: 10));
      expect(config.reconnectDelay, Duration.zero);
    });
  });

  test('every connection after the first reports a reconnection', () {
    fakeAsync((async) {
      connectFirstClient(async);
      clients.last.dropSocket();
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      clients.last.confirmConnection();
      machine.stop();
      machine.start();
      async.flushMicrotasks();
      clients.last.confirmConnection();

      expect(connections, [false, true, true]);
    });
  });

  test('ending the session forgets that it ever connected', () {
    fakeAsync((async) {
      connectFirstClient(async);
      machine.endSession();

      machine.start();
      async.flushMicrotasks();
      clients.last.confirmConnection();

      expect(connections, [false, false]);
    });
  });

  test('stopping while waiting cancels the pending reconnection', () {
    fakeAsync((async) {
      connectFirstClient(async);
      clients.last.dropSocket();

      machine.stop();
      async.elapse(const Duration(minutes: 1));
      async.flushMicrotasks();

      expect(clients, hasLength(1));
      expect(machine.state, RealtimeConnectionState.disconnected);
    });
  });
}
