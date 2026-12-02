import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/reconnect_delay.dart';

void main() {
  test('the waits double from 1s up to a 30s ceiling', () {
    final delays = [
      for (var failure = 0; failure < 8; failure++) reconnectDelayFor(failure),
    ];

    expect(delays.map((delay) => delay.inSeconds), [
      1,
      2,
      4,
      8,
      16,
      30,
      30,
      30,
    ]);
  });

  test('the same failure count always gives the same wait', () {
    expect(reconnectDelayFor(3), reconnectDelayFor(3));
  });
}
