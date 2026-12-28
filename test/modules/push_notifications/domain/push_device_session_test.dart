import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/failures/push_device_failure.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/push_device_session.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_device_platform.dart';

import '../push_notifications_fixtures.dart';
import '../push_notifications_mocks.dart';

void main() {
  late MockPushMessagingGateway gateway;
  late MockPushDeviceRepository repository;
  late StreamController<String> tokenRefreshes;
  late StreamController<bool> reachabilityChanges;
  late StreamController<bool> foregroundChanges;
  late PushDeviceSession session;

  setUpAll(() => registerFallbackValue(PushDevicePlatform.android));

  setUp(() {
    gateway = MockPushMessagingGateway();
    repository = MockPushDeviceRepository();
    tokenRefreshes = StreamController<String>.broadcast();
    reachabilityChanges = StreamController<bool>.broadcast();
    foregroundChanges = StreamController<bool>.broadcast();
    when(gateway.requestPermission).thenAnswer((_) async => true);
    when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
        .thenAnswer((_) async => pushToken);
    when(() => gateway.tokenRefreshes).thenAnswer((_) => tokenRefreshes.stream);
    when(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(() => repository.unregisterDevice(any()))
        .thenAnswer((_) async => const Ok(null));
    session = PushDeviceSession(
      gateway: gateway,
      repository: repository,
      platform: PushDevicePlatform.android,
      reachabilityChanges: reachabilityChanges.stream,
      foregroundChanges: foregroundChanges.stream,
    );
  });

  tearDown(() async {
    session.retryTimer?.cancel();
    await tokenRefreshes.close();
    await reachabilityChanges.close();
    await foregroundChanges.close();
  });

  test('registers the token as an android device', () async {
    await session.onSessionStarted();

    verify(
      () => repository.registerDevice(
        token: pushToken,
        platform: PushDevicePlatform.android,
      ),
    ).called(1);
  });

  test('does not register when notifications are denied', () async {
    when(gateway.requestPermission).thenAnswer((_) async => false);

    await session.onSessionStarted();

    verifyNever(
      () => gateway.readToken(reportFailure: any(named: 'reportFailure')),
    );
    verifyNever(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
      ),
    );
  });

  test('re-registers a refreshed token', () async {
    await session.onSessionStarted();

    tokenRefreshes.add(refreshedPushToken);
    await pumpEventQueue();

    verify(
      () => repository.registerDevice(
        token: refreshedPushToken,
        platform: PushDevicePlatform.android,
      ),
    ).called(1);
  });

  test('ending the session unregisters the registered token', () async {
    await session.onSessionStarted();

    await session.onSessionEnding();

    verify(() => repository.unregisterDevice(pushToken)).called(1);
  });

  test('ending the session stops following token refreshes', () async {
    await session.onSessionStarted();
    await session.onSessionEnding();

    tokenRefreshes.add(refreshedPushToken);
    await pumpEventQueue();

    verifyNever(
      () => repository.registerDevice(
        token: refreshedPushToken,
        platform: any(named: 'platform'),
      ),
    );
  });

  test('nothing to unregister when registration failed', () async {
    when(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
      ),
    ).thenAnswer((_) async => const Err(PushDeviceFailure.network));
    await session.onSessionStarted();

    await session.onSessionEnding();

    verifyNever(() => repository.unregisterDevice(any()));
  });

  test('no token means nothing is registered', () async {
    when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
        .thenAnswer((_) async => null);

    await session.onSessionStarted();
    await session.onSessionEnding();

    verifyNever(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
      ),
    );
    verifyNever(() => repository.unregisterDevice(any()));
  });

  test('a slow unregister does not hold sign-out past the timeout', () async {
    when(() => repository.unregisterDevice(any()))
        .thenAnswer((_) => Completer<Result<PushDeviceFailure, void>>().future);
    final quickSession = PushDeviceSession(
      gateway: gateway,
      repository: repository,
      platform: PushDevicePlatform.android,
      unregisterTimeout: const Duration(milliseconds: 10),
    );
    await quickSession.onSessionStarted();

    await expectLater(
      quickSession.onSessionEnding().timeout(const Duration(seconds: 1)),
      completes,
    );
  });

  test('retries reading and registering when connectivity returns', () async {
    var reads = 0;
    when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
        .thenAnswer((_) async => ++reads == 1 ? null : pushToken);

    await session.onSessionStarted();
    verifyNever(
      () => repository.registerDevice(
        token: any(named: 'token'),
        platform: any(named: 'platform'),
      ),
    );

    reachabilityChanges.add(false);
    reachabilityChanges.add(true);
    await pumpEventQueue();

    verify(
      () => repository.registerDevice(
        token: pushToken,
        platform: PushDevicePlatform.android,
      ),
    ).called(1);
  });

  test(
    'retries registering an already read token when connectivity returns',
    () async {
      var attempts = 0;
      when(
        () => repository.registerDevice(
          token: pushToken,
          platform: PushDevicePlatform.android,
        ),
      ).thenAnswer((_) async {
        attempts++;
        return attempts == 1
            ? const Err(PushDeviceFailure.network)
            : const Ok(null);
      });

      await session.onSessionStarted();
      expect(session.registeredToken, isNull);

      reachabilityChanges.add(false);
      reachabilityChanges.add(true);
      await pumpEventQueue();

      verify(
        () => gateway.readToken(reportFailure: any(named: 'reportFailure')),
      ).called(1);
      verify(
        () => repository.registerDevice(
          token: pushToken,
          platform: PushDevicePlatform.android,
        ),
      ).called(2);
      expect(session.registeredToken, pushToken);
    },
  );

  test(
    'retries reading on foreground resume when not yet registered',
    () async {
      var reads = 0;
      when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
          .thenAnswer((_) async => ++reads == 1 ? null : pushToken);

      await session.onSessionStarted();

      foregroundChanges.add(true);
      await pumpEventQueue();

      verify(
        () => repository.registerDevice(
          token: pushToken,
          platform: PushDevicePlatform.android,
        ),
      ).called(1);
    },
  );

  test(
    'cancels pending registration when session ends before readToken resolves',
    () async {
      final tokenCompleter = Completer<String?>();
      when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
          .thenAnswer((_) => tokenCompleter.future);

      final startFuture = session.onSessionStarted();
      await pumpEventQueue();
      await session.onSessionEnding();

      tokenCompleter.complete(pushToken);
      await startFuture;

      verifyNever(
        () => repository.registerDevice(
          token: any(named: 'token'),
          platform: any(named: 'platform'),
        ),
      );
      expect(session.registeredToken, isNull);
    },
  );

  test(
    'retries readToken with backoff without reporting intermediate errors',
    () {
      fakeAsync((async) {
        var reads = 0;
        when(() => gateway.readToken(reportFailure: false))
            .thenAnswer((_) async => ++reads < 3 ? null : pushToken);

        unawaited(session.onSessionStarted());
        async.flushMicrotasks();
        expect(reads, 1);

        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();
        expect(reads, 2);

        async.elapse(const Duration(seconds: 5));
        async.flushMicrotasks();
        expect(reads, 3);

        verify(
          () => repository.registerDevice(
            token: pushToken,
            platform: PushDevicePlatform.android,
          ),
        ).called(1);
        verifyNever(() => gateway.readToken(reportFailure: true));
      });
    },
  );

  test('reports failure once only after exhausting scheduled read retries', () {
    fakeAsync((async) {
      when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
          .thenAnswer((_) async => null);

      unawaited(session.onSessionStarted());
      async.flushMicrotasks();
      verify(() => gateway.readToken(reportFailure: false)).called(1);

      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 5));
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 10));
      async.flushMicrotasks();

      verify(() => gateway.readToken(reportFailure: false)).called(2);
      verify(() => gateway.readToken(reportFailure: true)).called(1);

      // Recovery attempts later in the same session do not re-report.
      reachabilityChanges.add(false);
      reachabilityChanges.add(true);
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 20));
      async.flushMicrotasks();

      verifyNever(() => gateway.readToken(reportFailure: true));
    });
  });

  test('retries registerDevice with backoff when backend fails', () {
    fakeAsync((async) {
      var attempts = 0;
      when(
        () => repository.registerDevice(
          token: pushToken,
          platform: PushDevicePlatform.android,
        ),
      ).thenAnswer((_) async {
        attempts++;
        return attempts == 1
            ? const Err(PushDeviceFailure.network)
            : const Ok(null);
      });

      unawaited(session.onSessionStarted());
      async.flushMicrotasks();
      expect(session.registeredToken, isNull);

      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();

      expect(session.registeredToken, pushToken);
      verify(
        () => repository.registerDevice(
          token: pushToken,
          platform: PushDevicePlatform.android,
        ),
      ).called(2);
    });
  });

  test('cancels scheduled retry timer when session ends', () {
    fakeAsync((async) {
      when(() => gateway.readToken(reportFailure: any(named: 'reportFailure')))
          .thenAnswer((_) async => null);

      unawaited(session.onSessionStarted());
      async.flushMicrotasks();
      verify(() => gateway.readToken(reportFailure: false)).called(1);

      unawaited(session.onSessionEnding());
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();

      verifyNever(
        () => gateway.readToken(reportFailure: any(named: 'reportFailure')),
      );
    });
  });
}
