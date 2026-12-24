import 'dart:async';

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
    when(gateway.readToken).thenAnswer((_) async => pushToken);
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

    verifyNever(gateway.readToken);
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
    when(gateway.readToken).thenAnswer((_) async => null);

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
    when(gateway.readToken)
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

      verify(gateway.readToken).called(1);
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
      when(gateway.readToken)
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
      when(gateway.readToken).thenAnswer((_) => tokenCompleter.future);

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
}
