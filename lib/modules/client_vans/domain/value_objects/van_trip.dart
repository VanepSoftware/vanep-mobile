import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';

class VanTrip extends Equatable {
  const VanTrip({
    required this.day,
    required this.leg,
    required this.time,
    required this.stops,
  });

  final DateTime day;
  final RouteLeg leg;

  // The first pickup of the trip.
  final ClockTime time;

  final List<VanTripStop> stops;

  List<String> get dependentNames => [
    for (final stop in stops) ...stop.dependentNames,
  ];

  @override
  List<Object?> get props => [day, leg, time, stops];
}

class VanTripStop extends Equatable {
  const VanTripStop({required this.schoolName, required this.dependentNames});

  final String schoolName;
  final List<String> dependentNames;

  @override
  List<Object?> get props => [schoolName, dependentNames];
}

typedef VanBoarding = ({
  String dependentName,
  String schoolName,
  RouteLeg leg,
  OperationShift shift,
  ClockTime time,
});

// The contract repeats every week, so a week from its start has every trip.
VanTrip? findNextVanTrip(Contract contract, DateTime now) {
  final today = calendarDayOf(now);
  final startsOn = calendarDayOf(contract.startsOn);
  final endsOn = calendarDayOf(contract.endsOn);
  final firstDay = startsOn.isAfter(today) ? startsOn : today;
  for (var offset = 0; offset <= DateTime.daysPerWeek; offset++) {
    final day = firstDay.add(Duration(days: offset));
    if (day.isAfter(endsOn)) return null;
    final boardings = boardingsOfDay(
      contract,
      day,
      from: day == today ? ClockTime(hour: now.hour, minute: now.minute) : null,
    );
    if (boardings.isNotEmpty) return tripOfBoardings(day, boardings);
  }
  return null;
}

bool hasVanTripOn(Contract contract, DateTime date) {
  final day = calendarDayOf(date);
  return !day.isBefore(calendarDayOf(contract.startsOn)) &&
      !day.isAfter(calendarDayOf(contract.endsOn)) &&
      boardingsOfDay(contract, day).isNotEmpty;
}

List<VanBoarding> boardingsOfDay(
  Contract contract,
  DateTime day, {
  ClockTime? from,
}) {
  final weekday = Weekday.values[day.weekday - 1];
  return [
    for (final item in contract.items)
      for (final slot in item.slots)
        if (slot.weekday == weekday &&
            (from == null || !from.isAfter(slot.pickupTime)))
          (
            dependentName: item.dependentName,
            schoolName: item.schoolName,
            leg: slot.leg,
            shift: slot.shift,
            time: slot.pickupTime,
          ),
  ];
}

VanTrip tripOfBoardings(DateTime day, List<VanBoarding> boardings) {
  final first = boardings.reduce(
    (earliest, boarding) =>
        earliest.time.isAfter(boarding.time) ? boarding : earliest,
  );
  final aboard = [
    for (final boarding in boardings)
      if (boarding.leg == first.leg && boarding.shift == first.shift) boarding,
  ];
  return VanTrip(
    day: day,
    leg: first.leg,
    time: first.time,
    stops: stopsOfBoardings(aboard),
  );
}

// Students of the same school get on or off together, in one stop.
List<VanTripStop> stopsOfBoardings(List<VanBoarding> boardings) {
  final bySchool = <String, List<VanBoarding>>{};
  for (final boarding in boardings) {
    bySchool.putIfAbsent(boarding.schoolName, () => []).add(boarding);
  }
  final schools = bySchool.keys.toList();
  final order = [...schools]
    ..sort((one, other) {
      final byTime = earliestTimeOf(bySchool[one]!)
          .compareTo(earliestTimeOf(bySchool[other]!));
      return byTime != 0
          ? byTime
          : schools.indexOf(one).compareTo(schools.indexOf(other));
    });
  return [
    for (final school in order)
      VanTripStop(
        schoolName: school,
        dependentNames: [
          for (final boarding in bySchool[school]!) boarding.dependentName,
        ],
      ),
  ];
}

ClockTime earliestTimeOf(List<VanBoarding> boardings) {
  return boardings
      .map((boarding) => boarding.time)
      .reduce((one, other) => one.isAfter(other) ? other : one);
}
