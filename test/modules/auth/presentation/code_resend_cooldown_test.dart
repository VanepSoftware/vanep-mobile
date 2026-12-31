import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/code_resend_cooldown.dart';

void main() {
  final start = DateTime(2026, 12, 31, 10);

  CodeResendCooldown cooldownOf(FakeAsync async, {required int seconds}) =>
      CodeResendCooldown(
        seconds: seconds,
        clock: () => start.add(async.elapsed),
      );

  test('counts down every second from the configured duration', () {
    fakeAsync((async) {
      final secondsLeft = <int>[];
      final cooldown = cooldownOf(async, seconds: 3);

      cooldown.start(secondsLeft.add);
      async.elapse(const Duration(seconds: 5));

      expect(secondsLeft, [3, 2, 1, 0]);
    });
  });

  test('restarting cancels the previous countdown', () {
    fakeAsync((async) {
      final secondsLeft = <int>[];
      final cooldown = cooldownOf(async, seconds: 2);

      cooldown.start(secondsLeft.add);
      async.elapse(const Duration(seconds: 1));
      cooldown.start(secondsLeft.add);
      async.elapse(const Duration(seconds: 3));

      expect(secondsLeft, [2, 1, 2, 1, 0]);
    });
  });

  test('cancel stops the countdown', () {
    fakeAsync((async) {
      final secondsLeft = <int>[];
      final cooldown = cooldownOf(async, seconds: 3);

      cooldown.start(secondsLeft.add);
      cooldown.cancel();
      async.elapse(const Duration(seconds: 3));

      expect(secondsLeft, [3]);
    });
  });

  test('counts until a given time', () {
    fakeAsync((async) {
      final secondsLeft = <int>[];
      final cooldown = cooldownOf(async, seconds: 60);

      cooldown.start(
        secondsLeft.add,
        until: start.add(const Duration(milliseconds: 1500)),
      );
      async.elapse(const Duration(seconds: 5));

      expect(secondsLeft, [2, 1, 0]);
    });
  });

  test('a time already past counts nothing', () {
    fakeAsync((async) {
      final secondsLeft = <int>[];

      cooldownOf(async, seconds: 60).start(
        secondsLeft.add,
        until: start.subtract(const Duration(seconds: 1)),
      );
      async.elapse(const Duration(seconds: 5));

      expect(secondsLeft, [0]);
    });
  });

  test('time spent with the app in the background counts', () {
    fakeAsync((async) {
      final secondsLeft = <int>[];
      var inBackground = Duration.zero;
      final cooldown = CodeResendCooldown(
        clock: () => start.add(async.elapsed + inBackground),
      );

      cooldown.start(secondsLeft.add);
      inBackground = const Duration(seconds: 40);
      async.elapse(const Duration(seconds: 1));
      cooldown.cancel();

      expect(secondsLeft, [60, 19]);
    });
  });
}
