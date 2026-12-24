import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';

void main() {
  test('a time on its own has no leading zero in the hour', () {
    expect(formatShortClockTime(const ClockTime(hour: 6, minute: 5)), '6:05');
    expect(
      formatShortClockTime(const ClockTime(hour: 12, minute: 40)),
      '12:40',
    );
  });

  test('a time in a table keeps both digits', () {
    expect(formatClockTime(const ClockTime(hour: 6, minute: 5)), '06:05');
  });
}
