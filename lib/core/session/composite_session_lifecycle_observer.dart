import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';

class CompositeSessionLifecycleObserver implements SessionLifecycleObserver {
  final List<SessionLifecycleObserver> observers = [];

  void add(SessionLifecycleObserver observer) => observers.add(observer);

  @override
  Future<void> onSessionStarted() =>
      forwardToAll((observer) => observer.onSessionStarted());

  @override
  Future<void> onSessionEnding() =>
      forwardToAll((observer) => observer.onSessionEnding());

  Future<void> forwardToAll(
    Future<void> Function(SessionLifecycleObserver observer) action,
  ) async {
    Object? firstError;
    StackTrace? firstStackTrace;
    for (final observer in observers) {
      try {
        await action(observer);
      } on Object catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }
    if (firstError != null) {
      Error.throwWithStackTrace(firstError, firstStackTrace!);
    }
  }
}
