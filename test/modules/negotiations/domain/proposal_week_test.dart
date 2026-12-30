import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_week.dart';

import '../negotiations_fixtures.dart';

const noon = ClockTime(hour: 12, minute: 0);
const halfPastNoon = ClockTime(hour: 12, minute: 30);
const eleven = ClockTime(hour: 11, minute: 0);

void main() {
  final week = ProposalDraftItem.fromRequestItem(
    TestDriverRequestItem(
      days: roundTripOn([Weekday.monday, Weekday.tuesday, Weekday.wednesday]),
    ),
  ).withMainTime(RouteLeg.outbound, noon);

  test('the main time fills every day without a time', () {
    expect(week.mainTimeOf(RouteLeg.outbound), noon);
    expect(week.timeOf(Weekday.wednesday, RouteLeg.outbound), noon);
    expect(week.mainTimeOf(RouteLeg.homebound), isNull);
    expect(week.hasAllTimes, isFalse);
    expect(week.withMainTime(RouteLeg.homebound, noon).hasAllTimes, isTrue);
  });

  test('changing the main time keeps the day that has another one', () {
    final updated = week
        .withDayTimes(Weekday.tuesday, {RouteLeg.outbound: halfPastNoon})
        .withMainTime(RouteLeg.outbound, eleven);

    expect(updated.mainTimeOf(RouteLeg.outbound), eleven);
    expect(updated.differentTimesOn(Weekday.monday), isEmpty);
    expect(updated.differentTimesOn(Weekday.tuesday), {
      RouteLeg.outbound: halfPastNoon,
    });
  });

  test('a day goes back to the main time', () {
    final updated = week.withDayTimes(Weekday.tuesday, {
      RouteLeg.outbound: halfPastNoon,
    });

    expect(updated.withMainTimesOn(Weekday.tuesday), week);
  });

  test('a weekend day has a column only when it was requested', () {
    expect(week.weekColumns, weekdaysMondayToFriday);
    expect(
      ProposalDraftItem.fromRequestItem(
        TestDriverRequestItem(days: roundTripOn([Weekday.saturday])),
      ).weekColumns,
      [...weekdaysMondayToFriday, Weekday.saturday],
    );
  });

  test('a day without legs is not ridden', () {
    final updated = week
        .withLeg(Weekday.monday, RouteLeg.outbound, enabled: false)
        .withLeg(Weekday.monday, RouteLeg.homebound, enabled: false);

    expect(updated.riddenDays, [Weekday.tuesday, Weekday.wednesday]);
    expect(updated.daysOf(RouteLeg.outbound), [
      Weekday.tuesday,
      Weekday.wednesday,
    ]);
  });
}
