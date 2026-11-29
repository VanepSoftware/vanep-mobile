import 'dart:async';

import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/realtime_connection_machine.dart';

const backgroundGracePeriod = Duration(seconds: 30);

class ChatRealtimeSession implements SessionLifecycleObserver {
  ChatRealtimeSession({
    required this.connection,
    required Stream<bool> foregroundChanges,
    required Stream<bool> reachabilityChanges,
    this.gracePeriod = backgroundGracePeriod,
  }) {
    subscriptions = [
      foregroundChanges.listen(handleForegroundChange),
      reachabilityChanges.listen(handleReachabilityChange),
    ];
  }

  final RealtimeConnectionMachine connection;
  final Duration gracePeriod;

  late final List<StreamSubscription<bool>> subscriptions;
  Timer? backgroundTimer;
  bool signedIn = false;
  bool inForeground = true;
  bool isReachable = true;

  @override
  Future<void> onSessionStarted() async {
    signedIn = true;
    if (inForeground) connection.start();
  }

  @override
  Future<void> onSessionEnding() async {
    signedIn = false;
    backgroundTimer?.cancel();
    connection.endSession();
  }

  void handleForegroundChange(bool foreground) {
    inForeground = foreground;
    backgroundTimer?.cancel();
    if (!foreground) {
      backgroundTimer = Timer(gracePeriod, () => connection.stop());
      return;
    }
    if (!signedIn) return;
    if (connection.state == RealtimeConnectionState.disconnected) {
      connection.start();
    } else {
      connection.onForeground();
    }
  }

  void handleReachabilityChange(bool reachable) {
    final regained = reachable && !isReachable;
    isReachable = reachable;
    if (regained && signedIn && inForeground) {
      connection.onConnectivityRestored();
    }
  }

  Future<void> dispose() async {
    backgroundTimer?.cancel();
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  }
}
