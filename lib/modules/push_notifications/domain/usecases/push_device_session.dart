import 'dart:async';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/repositories/push_device_repository.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/repositories/push_messaging_gateway.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_device_platform.dart';

const defaultUnregisterDeviceTimeout = Duration(seconds: 5);

const defaultPushRegistrationRetryDelays = <Duration>[
  Duration(seconds: 2),
  Duration(seconds: 5),
  Duration(seconds: 10),
];

class PushDeviceSession implements SessionLifecycleObserver {
  PushDeviceSession({
    required this.gateway,
    required this.repository,
    required this.platform,
    this.unregisterTimeout = defaultUnregisterDeviceTimeout,
    this.retryDelays = defaultPushRegistrationRetryDelays,
    this.reachabilityChanges,
    this.foregroundChanges,
  });

  final PushMessagingGateway gateway;

  final PushDeviceRepository repository;

  final PushDevicePlatform platform;

  final Duration unregisterTimeout;

  final List<Duration> retryDelays;

  final Stream<bool>? reachabilityChanges;

  final Stream<bool>? foregroundChanges;

  StreamSubscription<String>? tokenRefreshSubscription;

  StreamSubscription<bool>? reachabilitySubscription;

  StreamSubscription<bool>? foregroundSubscription;

  Timer? retryTimer;

  String? registeredToken;

  String? pendingToken;

  bool signedIn = false;

  bool permissionGranted = false;

  bool isReachable = true;

  bool isSyncing = false;

  bool hasReportedReadFailure = false;

  int retryCount = 0;

  int attemptId = 0;

  @override
  Future<void> onSessionStarted() async {
    final attempt = ++attemptId;
    signedIn = true;
    permissionGranted = false;
    pendingToken = null;
    isReachable = true;
    hasReportedReadFailure = false;
    retryCount = 0;
    retryTimer?.cancel();
    retryTimer = null;
    await cancelSubscriptions();
    if (!await gateway.requestPermission()) return;
    if (attempt != attemptId) return;
    permissionGranted = true;
    tokenRefreshSubscription = gateway.tokenRefreshes.listen(
      (token) => unawaited(handleTokenRefresh(token)),
    );
    reachabilitySubscription = reachabilityChanges?.listen(
      handleReachabilityChange,
    );
    foregroundSubscription = foregroundChanges?.listen(handleForegroundChange);
    await syncRegistration(attempt);
  }

  Future<void> syncRegistration(int attempt) async {
    if (attempt != attemptId || !signedIn || isSyncing) return;
    retryTimer?.cancel();
    retryTimer = null;
    isSyncing = true;
    try {
      if (pendingToken == null) {
        final isFinalScheduledAttempt = retryCount >= retryDelays.length;
        final reportFailure =
            isFinalScheduledAttempt && !hasReportedReadFailure;
        final token = await gateway.readToken(reportFailure: reportFailure);
        if (attempt != attemptId || !signedIn) return;
        if (token == null) {
          if (reportFailure) hasReportedReadFailure = true;
          scheduleRetry(attempt);
          return;
        }
        hasReportedReadFailure = false;
        if (token != registeredToken) {
          pendingToken ??= token;
        }
      }
      final tokenToRegister = pendingToken;
      if (tokenToRegister != null && registeredToken != tokenToRegister) {
        final ok = await registerToken(tokenToRegister);
        if (attempt != attemptId || !signedIn) return;
        if (!ok) {
          scheduleRetry(attempt);
          return;
        }
      }
      retryCount = 0;
    } finally {
      if (attempt == attemptId) isSyncing = false;
    }
  }

  void scheduleRetry(int attempt) {
    if (attempt != attemptId || !signedIn || retryCount >= retryDelays.length) {
      return;
    }
    final delay = retryDelays[retryCount++];
    retryTimer = Timer(delay, () => unawaited(syncRegistration(attempt)));
  }

  Future<void> handleTokenRefresh(String token) async {
    final attempt = attemptId;
    retryTimer?.cancel();
    retryTimer = null;
    retryCount = 0;
    final ok = await registerToken(token);
    if (attempt != attemptId || !signedIn || ok || isSyncing) return;
    scheduleRetry(attempt);
  }

  Future<bool> registerToken(String token) async {
    final attempt = attemptId;
    if (!signedIn) return false;
    pendingToken = token;
    final result = await repository.registerDevice(
      token: token,
      platform: platform,
    );
    if (attempt != attemptId || !signedIn) return false;
    if (result.isOk) {
      registeredToken = token;
      if (pendingToken == token) pendingToken = null;
      return true;
    }
    return false;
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
    retryTimer?.cancel();
    retryTimer = null;
    retryCount = 0;
    unawaited(syncRegistration(attemptId));
  }

  @override
  Future<void> onSessionEnding() async {
    attemptId++;
    signedIn = false;
    permissionGranted = false;
    isSyncing = false;
    pendingToken = null;
    hasReportedReadFailure = false;
    retryCount = 0;
    retryTimer?.cancel();
    retryTimer = null;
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
