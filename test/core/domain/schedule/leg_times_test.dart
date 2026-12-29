import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/leg_times.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';

import '../../../modules/negotiations/negotiations_fixtures.dart';

void main() {
  test('lists the time of each day of the leg', () {
    final times = timesOfLeg(
      roundTripSlotsOn(weekdaysMondayToFriday),
      RouteLeg.outbound,
    );

    expect(times.byDay.keys, weekdaysMondayToFriday);
    expect(
      times.byDay.values,
      everyElement(const ClockTime(hour: 12, minute: 5)),
    );
  });

  test('keeps a time that changes on one day, in the order of the week', () {
    final times = timesOfLeg([
      ...roundTripSlotsOn([Weekday.monday, Weekday.tuesday]),
      const TestScheduleSlot(
        weekday: Weekday.wednesday,
        leg: RouteLeg.homebound,
        pickupTime: ClockTime(hour: 12, minute: 30),
      ),
    ], RouteLeg.homebound);

    expect(
      times.byDay[Weekday.wednesday],
      const ClockTime(hour: 12, minute: 30),
    );
    expect(times.byDay.keys, [
      Weekday.monday,
      Weekday.tuesday,
      Weekday.wednesday,
    ]);
  });

  test('a leg without slots has no time', () {
    final times = timesOfLeg([
      const TestScheduleSlot(weekday: Weekday.monday, leg: RouteLeg.outbound),
    ], RouteLeg.homebound);

    expect(times.byDay, isEmpty);
  });
}
