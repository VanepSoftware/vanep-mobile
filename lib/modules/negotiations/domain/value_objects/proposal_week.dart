import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// A week as it is edited: one main time per leg, and the days that have
// another time.
extension ProposalWeek on ProposalDraftItem {
  List<Weekday> daysOf(RouteLeg leg) => [
    for (final weekday in Weekday.values)
      if (isEnabled(weekday, leg)) weekday,
  ];

  // The columns of the week: Monday to Friday, and a weekend day only when it
  // was requested.
  List<Weekday> get weekColumns => [
    for (final weekday in Weekday.values)
      if (weekdaysMondayToFriday.contains(weekday) ||
          RouteLeg.values.any((leg) => isRequested(weekday, leg)))
        weekday,
  ];

  List<Weekday> get riddenDays => [
    for (final weekday in Weekday.values)
      if (RouteLeg.values.any((leg) => isEnabled(weekday, leg))) weekday,
  ];

  // The time most days have; the earliest day decides a tie.
  ClockTime? mainTimeOf(RouteLeg leg) {
    final daysByTime = <ClockTime, int>{};
    for (final weekday in daysOf(leg)) {
      if (timeOf(weekday, leg) case final time?) {
        daysByTime[time] = (daysByTime[time] ?? 0) + 1;
      }
    }
    ClockTime? main;
    for (final MapEntry(key: time, value: days) in daysByTime.entries) {
      if (main == null || days > daysByTime[main]!) main = time;
    }
    return main;
  }

  // The legs of a day whose time is not the main one.
  Map<RouteLeg, ClockTime> differentTimesOn(Weekday weekday) => {
    for (final leg in RouteLeg.values)
      if (timeOf(weekday, leg) case final time? when time != mainTimeOf(leg))
        leg: time,
  };

  bool get hasAllTimes => !timesBySlot.containsValue(null);

  // The days with another time keep it.
  ProposalDraftItem withMainTime(RouteLeg leg, ClockTime time) {
    final previous = mainTimeOf(leg);
    return withTimesOn(leg, {
      for (final weekday in daysOf(leg))
        if (timeOf(weekday, leg) case final current
            when current == null || current == previous)
          weekday: time,
    });
  }

  ProposalDraftItem withDayTimes(
    Weekday weekday,
    Map<RouteLeg, ClockTime> times,
  ) {
    var updated = this;
    for (final MapEntry(key: leg, value: time) in times.entries) {
      updated = updated.withTime(weekday, leg, time);
    }
    return updated;
  }

  ProposalDraftItem withMainTimesOn(Weekday weekday) {
    return withDayTimes(weekday, {
      for (final leg in differentTimesOn(weekday).keys) leg: mainTimeOf(leg)!,
    });
  }

  ProposalDraftItem withTimesOn(RouteLeg leg, Map<Weekday, ClockTime> times) {
    var updated = this;
    for (final MapEntry(key: weekday, value: time) in times.entries) {
      updated = updated.withTime(weekday, leg, time);
    }
    return updated;
  }
}
