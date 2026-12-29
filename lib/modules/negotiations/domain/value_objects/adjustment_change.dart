import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_summary.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_comparison.dart';

// What a suggestion changes in a proposal, with the old and the new values.
sealed class AdjustmentChange extends Equatable {
  const AdjustmentChange();

  // True when the suggestion is equal to the proposal.
  bool get isEmpty;
}

final class PriceAdjustmentChange extends AdjustmentChange {
  const PriceAdjustmentChange({
    required this.beforeCents,
    required this.afterCents,
  });

  final int beforeCents;

  final int afterCents;

  @override
  bool get isEmpty => beforeCents == afterCents;

  @override
  List<Object?> get props => [beforeCents, afterCents];
}

final class InstallmentsAdjustmentChange extends AdjustmentChange {
  const InstallmentsAdjustmentChange({
    required this.before,
    required this.after,
  });

  final int before;

  final int after;

  @override
  bool get isEmpty => before == after;

  @override
  List<Object?> get props => [before, after];
}

final class PeriodAdjustmentChange extends AdjustmentChange {
  const PeriodAdjustmentChange({
    required this.startsOnBefore,
    required this.startsOnAfter,
    required this.endsOnBefore,
    required this.endsOnAfter,
  });

  final DateTime startsOnBefore;

  final DateTime startsOnAfter;

  final DateTime endsOnBefore;

  final DateTime endsOnAfter;

  bool get hasNewStart => startsOnBefore != startsOnAfter;

  bool get hasNewEnd => endsOnBefore != endsOnAfter;

  @override
  bool get isEmpty => !hasNewStart && !hasNewEnd;

  @override
  List<Object?> get props => [
    startsOnBefore,
    startsOnAfter,
    endsOnBefore,
    endsOnAfter,
  ];
}

final class ScheduleAdjustmentChange extends AdjustmentChange {
  const ScheduleAdjustmentChange({required this.students});

  // Only the students with a day that differs.
  final List<StudentWeekChange> students;

  @override
  bool get isEmpty => students.isEmpty;

  @override
  List<Object?> get props => [students];
}

class StudentWeekChange extends Equatable {
  const StudentWeekChange({
    required this.dependentToken,
    required this.dependentFirstName,
    required this.days,
  });

  final String dependentToken;

  final String dependentFirstName;

  final List<WeekdayChange> days;

  @override
  List<Object?> get props => [dependentToken, dependentFirstName, days];
}

// The times of the legs of one weekday. A day without a leg is not ridden.
class WeekdayChange extends Equatable {
  const WeekdayChange({
    required this.weekday,
    required this.before,
    required this.after,
  });

  final Weekday weekday;

  final Map<RouteLeg, ClockTime> before;

  final Map<RouteLeg, ClockTime> after;

  // False when only the times differ.
  bool get hasNewLegs => !haveSameKeys(before, after);

  List<RouteLeg> get changedLegs => [
    for (final leg in RouteLeg.values)
      if (before[leg] != after[leg]) leg,
  ];

  @override
  List<Object?> get props => [weekday, before, after];
}

AdjustmentChange describeAdjustmentChange(
  Proposal proposal,
  ProposalAdjustmentSuggestion suggestion,
) {
  return switch (suggestion) {
    PriceSuggestion(:final installmentAmountCents) => PriceAdjustmentChange(
      beforeCents: proposal.installmentAmountCents,
      afterCents: installmentAmountCents,
    ),
    InstallmentsSuggestion(:final installments) => InstallmentsAdjustmentChange(
      before: proposal.installments,
      after: installments,
    ),
    PeriodSuggestion(:final startsOn, :final endsOn) => PeriodAdjustmentChange(
      startsOnBefore: proposal.startsOn,
      startsOnAfter: startsOn,
      endsOnBefore: proposal.endsOn,
      endsOnAfter: endsOn,
    ),
    ScheduleSuggestion() => describeScheduleChange(proposal, suggestion),
  };
}

// A list row has only the price and the installments of the proposal, so the
// other types have nothing to be compared with there.
AdjustmentChange? describeAdjustmentChangeOfSummary(
  ProposalSummary proposal,
  ProposalAdjustmentSuggestion suggestion,
) {
  return switch (suggestion) {
    PriceSuggestion(:final installmentAmountCents) => PriceAdjustmentChange(
      beforeCents: proposal.installmentAmountCents,
      afterCents: installmentAmountCents,
    ),
    InstallmentsSuggestion(:final installments) => InstallmentsAdjustmentChange(
      before: proposal.installments,
      after: installments,
    ),
    PeriodSuggestion() || ScheduleSuggestion() => null,
  };
}

ScheduleAdjustmentChange describeScheduleChange(
  Proposal proposal,
  ScheduleSuggestion suggestion,
) {
  final newWeeks = {
    for (final student in suggestion.students)
      student.dependentToken: student.slots,
  };
  return ScheduleAdjustmentChange(
    students: [
      for (final item in proposal.items)
        if (newWeeks[item.dependentToken] case final newWeek?)
          if (findWeekdayChanges(item.slots, newWeek) case final days
              when days.isNotEmpty)
            StudentWeekChange(
              dependentToken: item.dependentToken,
              dependentFirstName: item.dependentFirstName,
              days: days,
            ),
    ],
  );
}

List<WeekdayChange> findWeekdayChanges(
  List<ScheduleSlot> previousWeek,
  List<ScheduleSlot> newWeek,
) {
  final changes = [
    for (final weekday in Weekday.values)
      WeekdayChange(
        weekday: weekday,
        before: legTimesOn(weekday, previousWeek),
        after: legTimesOn(weekday, newWeek),
      ),
  ];
  return [
    for (final change in changes)
      if (change.changedLegs.isNotEmpty) change,
  ];
}

Map<RouteLeg, ClockTime> legTimesOn(
  Weekday weekday,
  Iterable<ScheduleSlot> slots,
) {
  return {
    for (final slot in slots)
      if (slot.weekday == weekday) slot.leg: slot.pickupTime,
  };
}
