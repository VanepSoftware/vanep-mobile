import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

// Where a signed contract is in its term, by its status and today's date.
enum ContractPhase { upcoming, startsToday, inForce, ended }

// A signed contract whose start already came, still waiting for the API's
// daily run to make it active, counts as in force.
ContractPhase? contractPhaseOf({
  required ContractStatus? status,
  required DateTime startsOn,
  required DateTime today,
}) {
  final start = calendarDayOf(startsOn);
  final day = calendarDayOf(today);
  return switch (status) {
    ContractStatus.signed when start.isAfter(day) => ContractPhase.upcoming,
    ContractStatus.signed ||
    ContractStatus.active when start == day => ContractPhase.startsToday,
    ContractStatus.signed ||
    ContractStatus.active ||
    ContractStatus.suspended => ContractPhase.inForce,
    ContractStatus.ended => ContractPhase.ended,
    _ => null,
  };
}

// Calendar days from today to the start: 43 from 20/12/2026 to 1/2/2027.
int daysUntilStart({required DateTime startsOn, required DateTime today}) {
  return calendarDayOf(startsOn).difference(calendarDayOf(today)).inDays;
}

DateTime calendarDayOf(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);
