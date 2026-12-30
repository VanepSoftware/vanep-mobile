import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';

// What the family asks to change, by type. "Other" has no suggestion: only its
// message says what changes.
sealed class ProposalAdjustmentSuggestion extends Equatable {
  const ProposalAdjustmentSuggestion();

  ProposalAdjustmentField get field;
}

final class PriceSuggestion extends ProposalAdjustmentSuggestion {
  const PriceSuggestion({required this.installmentAmountCents});

  final int installmentAmountCents;

  @override
  ProposalAdjustmentField get field => ProposalAdjustmentField.price;

  @override
  List<Object?> get props => [installmentAmountCents];
}

final class InstallmentsSuggestion extends ProposalAdjustmentSuggestion {
  const InstallmentsSuggestion({required this.installments});

  final int installments;

  @override
  ProposalAdjustmentField get field => ProposalAdjustmentField.installments;

  @override
  List<Object?> get props => [installments];
}

final class PeriodSuggestion extends ProposalAdjustmentSuggestion {
  const PeriodSuggestion({required this.startsOn, required this.endsOn});

  final DateTime startsOn;

  final DateTime endsOn;

  @override
  ProposalAdjustmentField get field => ProposalAdjustmentField.period;

  @override
  List<Object?> get props => [startsOn, endsOn];
}

final class ScheduleSuggestion extends ProposalAdjustmentSuggestion {
  const ScheduleSuggestion({required this.students});

  // Only the students that change.
  final List<StudentWeekSuggestion> students;

  @override
  ProposalAdjustmentField get field => ProposalAdjustmentField.schedule;

  @override
  List<Object?> get props => [students];
}

class StudentWeekSuggestion extends Equatable {
  const StudentWeekSuggestion({
    required this.dependentToken,
    required this.slots,
  });

  final String dependentToken;

  // The whole new week, not only the days that differ.
  final List<ScheduleSlot> slots;

  @override
  List<Object?> get props => [dependentToken, slots];
}

ProposalAdjustmentField adjustmentFieldOf(
  ProposalAdjustmentSuggestion? suggestion,
) {
  return suggestion?.field ?? ProposalAdjustmentField.other;
}
