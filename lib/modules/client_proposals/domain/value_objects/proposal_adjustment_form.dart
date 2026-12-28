import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_week.dart';

// What the family is filling in to ask for an adjustment. It starts from the
// proposal, and only the chosen field is sent.
class ProposalAdjustmentForm extends Equatable {
  const ProposalAdjustmentForm({
    required this.proposal,
    required this.weeks,
    required this.installments,
    required this.startsOn,
    required this.endsOn,
    this.field,
    this.installmentAmountCents,
    this.note = '',
  });

  factory ProposalAdjustmentForm.of(Proposal proposal, ServiceRequest request) {
    return ProposalAdjustmentForm(
      proposal: proposal,
      weeks: [
        for (final item in request.items)
          if (proposal.items.any(
            (proposed) => proposed.dependentToken == item.dependentToken,
          ))
            fillItemFromProposal(
              ProposalDraftItem.fromRequestItem(item),
              proposal,
            ),
      ],
      installments: proposal.installments,
      startsOn: proposal.startsOn,
      endsOn: proposal.endsOn,
    );
  }

  final Proposal proposal;

  final ProposalAdjustmentField? field;

  final int? installmentAmountCents;

  final int installments;

  // One per student, in the order of the request.
  final List<ProposalDraftItem> weeks;

  final DateTime startsOn;

  final DateTime endsOn;

  final String note;

  bool get hasStudentWithoutLeg => weeks.any((week) => !week.hasAnyLeg);

  List<StudentWeekSuggestion> get changedWeeks => [
    for (final item in proposal.items)
      for (final week in weeks)
        if (week.dependentToken == item.dependentToken &&
            findWeekdayChanges(item.slots, week.slotsToSend).isNotEmpty)
          StudentWeekSuggestion(
            dependentToken: week.dependentToken,
            slots: week.slotsToSend,
          ),
  ];

  ProposalAdjustmentSuggestion? get suggestion => switch (field) {
    ProposalAdjustmentField.price => switch (installmentAmountCents) {
      final cents? => PriceSuggestion(installmentAmountCents: cents),
      null => null,
    },
    ProposalAdjustmentField.installments => InstallmentsSuggestion(
      installments: installments,
    ),
    ProposalAdjustmentField.schedule => ScheduleSuggestion(
      students: changedWeeks,
    ),
    ProposalAdjustmentField.period => PeriodSuggestion(
      startsOn: startsOn,
      endsOn: endsOn,
    ),
    ProposalAdjustmentField.other || null => null,
  };

  ProposalAdjustmentDraft get draft =>
      ProposalAdjustmentDraft(field: field, suggestion: suggestion, note: note);

  Set<ProposalDraftError> periodErrorsOn(DateTime today) =>
      findPeriodErrors(startsOn, endsOn, today: today);

  bool canBeSentOn(DateTime today) {
    if (validateProposalAdjustmentDraft(draft).isNotEmpty) return false;
    final suggestion = this.suggestion;
    if (suggestion == null) return true;
    return !describeAdjustmentChange(proposal, suggestion).isEmpty &&
        switch (field) {
          ProposalAdjustmentField.schedule =>
            !hasStudentWithoutLeg && weeks.every((week) => week.hasAllTimes),
          ProposalAdjustmentField.period => periodErrorsOn(today).isEmpty,
          _ => true,
        };
  }

  ProposalAdjustmentForm withWeek(ProposalDraftItem changed) {
    return copyWith(
      weeks: [
        for (final week in weeks)
          week.dependentToken == changed.dependentToken ? changed : week,
      ],
    );
  }

  ProposalAdjustmentForm copyWith({
    ProposalAdjustmentField? field,
    Replace<int?>? installmentAmountCents,
    int? installments,
    List<ProposalDraftItem>? weeks,
    DateTime? startsOn,
    DateTime? endsOn,
    String? note,
  }) {
    return ProposalAdjustmentForm(
      proposal: proposal,
      field: field ?? this.field,
      installmentAmountCents: installmentAmountCents != null
          ? installmentAmountCents()
          : this.installmentAmountCents,
      installments: installments ?? this.installments,
      weeks: weeks ?? this.weeks,
      startsOn: startsOn ?? this.startsOn,
      endsOn: endsOn ?? this.endsOn,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
    proposal,
    field,
    installmentAmountCents,
    installments,
    weeks,
    startsOn,
    endsOn,
    note,
  ];
}
