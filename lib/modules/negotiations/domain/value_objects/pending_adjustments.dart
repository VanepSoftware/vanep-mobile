import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

// Only an open version waits for an answer: a newer version answers the
// adjustments of the previous one without an answeredAt.
List<ProposalAdjustment> pendingAdjustmentsOf(Proposal proposal) {
  if (proposal.status != ProposalStatus.sent) return const [];
  return [
    for (final adjustment in proposal.adjustments)
      if (adjustment.answeredAt == null) adjustment,
  ];
}

// What accepting applies: the latest suggestion of each type and, for the
// schedule, of each student. "Other" has nothing to apply.
List<ProposalAdjustmentSuggestion> latestSuggestionsOf(
  List<ProposalAdjustment> adjustments,
) {
  final latestByField =
      <ProposalAdjustmentField, ProposalAdjustmentSuggestion>{};
  final latestWeekByStudent = <String, StudentWeekSuggestion>{};
  final oldestFirst = [...adjustments]
    ..sort((first, second) => first.createdAt.compareTo(second.createdAt));
  for (final adjustment in oldestFirst) {
    switch (adjustment.suggestion) {
      case null:
        break;
      case ScheduleSuggestion(:final students):
        for (final student in students) {
          latestWeekByStudent[student.dependentToken] = student;
        }
        latestByField[ProposalAdjustmentField.schedule] = ScheduleSuggestion(
          students: [...latestWeekByStudent.values],
        );
      case final suggestion:
        latestByField[suggestion.field] = suggestion;
    }
  }
  return [
    for (final field in ProposalAdjustmentField.values) ?latestByField[field],
  ];
}
