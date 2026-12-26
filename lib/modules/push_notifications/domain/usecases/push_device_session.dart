import 'dart:async';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/repositories/push_device_repository.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/repositories/push_messaging_gateway.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_device_platform.dart';

const defaultUnregisterDeviceTimeout = Duration(seconds: 5);

class PushDeviceSession implements SessionLifecycleObserver {
  PushDeviceSession({
    required this.gateway,
    required this.repository,
    required this.platform,
    this.unregisterTimeout = defaultUnregisterDeviceTimeout,
    this.reachabilityChanges,
    this.foregroundChanges,
  });

  final PushMessagingGateway gateway;

  final PushDeviceRepository repository;

  final PushDevicePlatform platform;

  final Duration unregisterTimeout;

  final Stream<bool>? reachabilityChanges;

  final Stream<bool>? foregroundChanges;

  StreamSubscription<String>? tokenRefreshSubscription;

  StreamSubscription<bool>? reachabilitySubscription;

  StreamSubscription<bool>? foregroundSubscription;

  String? registeredToken;

  String? pendingToken;

  bool signedIn = false;

  bool permissionGranted = false;

  bool isReachable = true;

  bool isSyncing = false;

  int attemptId = 0;

  @override
  Future<void> onSessionStarted() async {
    final attempt = ++attemptId;
    signedIn = true;
    permissionGranted = false;
    pendingToken = null;
    isReachable = true;
    await cancelSubscriptions();
    if (!await gateway.requestPermission()) return;
    if (attempt != attemptId) return;
    permissionGranted = true;
    tokenRefreshSubscription = gateway.tokenRefreshes.listen(
      (token) => unawaited(registerToken(token)),
    );
    reachabilitySubscription = reachabilityChanges?.listen(
      handleReachabilityChange,
    );
    foregroundSubscription = foregroundChanges?.listen(handleForegroundChange);
    await syncRegistration(attempt);
  }

  Future<void> syncRegistration(int attempt) async {
    if (attempt != attemptId || !signedIn || isSyncing) return;
    isSyncing = true;
    try {
      if (pendingToken == null) {
        final token = await gateway.readToken();
        if (attempt != attemptId || !signedIn) return;
        if (token != null && token != registeredToken) {
          pendingToken ??= token;
        }
      }
      final tokenToRegister = pendingToken;
      if (tokenToRegister != null && registeredToken != tokenToRegister) {
        await registerToken(tokenToRegister);
      }
    } finally {
      if (attempt == attemptId) isSyncing = false;
    }
  }

  Future<void> registerToken(String token) async {
    final attempt = attemptId;
    if (!signedIn) return;
    pendingToken = token;
    final result = await repository.registerDevice(
      token: token,
      platform: platform,
    );
    if (attempt != attemptId || !signedIn) return;
    if (result.isOk) {
      registeredToken = token;
      if (pendingToken == token) pendingToken = null;
    }
  }

  void handleReachabilityChange(bool reachable) {
    final regained = reachable && !isReachable;
    isReachable = reachable;
    if (regained) retryIfNeeded();
  }

  void handleForegroundChange(bool foreground) {
    if (foreground) retryIfNeeded();
  }

  void retryIfNeeded() {
    if (!signedIn || !permissionGranted || isSyncing) return;
    if (registeredToken != null && pendingToken == null) return;
    unawaited(syncRegistration(attemptId));
  }

  @override
  Future<void> onSessionEnding() async {
    attemptId++;
    signedIn = false;
    permissionGranted = false;
    isSyncing = false;
    pendingToken = null;
    await cancelSubscriptions();
    final token = registeredToken;
    registeredToken = null;
    if (token == null) return;
    await repository
        .unregisterDevice(token)
        .timeout(unregisterTimeout, onTimeout: () => const Ok(null));
  }

  Future<void> cancelSubscriptions() async {
    await tokenRefreshSubscription?.cancel();
    tokenRefreshSubscription = null;
    await reachabilitySubscription?.cancel();
    reachabilitySubscription = null;
    await foregroundSubscription?.cancel();
    foregroundSubscription = null;
  }
}
