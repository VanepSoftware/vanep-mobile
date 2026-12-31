import 'dart:async';

const int defaultResendCooldownSeconds = 60;

/// Counts by the clock: the ticks stop while the app is in the background,
/// which is where the person goes to look for the code.
class CodeResendCooldown {
  CodeResendCooldown({
    this.seconds = defaultResendCooldownSeconds,
    this.clock = DateTime.now,
  });

  final int seconds;
  final DateTime Function() clock;
  Timer? _timer;

  void start(void Function(int secondsLeft) onSecondsLeft, {DateTime? until}) {
    cancel();
    final end = until ?? clock().add(Duration(seconds: seconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      announceSecondsUntil(end, onSecondsLeft);
    });
    announceSecondsUntil(end, onSecondsLeft);
  }

  void announceSecondsUntil(
    DateTime end,
    void Function(int secondsLeft) onSecondsLeft,
  ) {
    final left = end.difference(clock()).inMilliseconds;
    if (left <= 0) cancel();
    onSecondsLeft(left <= 0 ? 0 : (left / 1000).ceil());
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}
