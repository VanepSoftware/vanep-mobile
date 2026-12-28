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

// What accepting applies: the latest suggestion of each type. "Other" has
// nothing to apply, so with only that the list is empty.
List<ProposalAdjustmentSuggestion> latestSuggestionsOf(
  List<ProposalAdjustment> adjustments,
) {
  final latestByField = <ProposalAdjustmentField, ProposalAdjustment>{};
  for (final adjustment in adjustments) {
    final current = latestByField[adjustment.field];
    if (current == null || !adjustment.createdAt.isBefore(current.createdAt)) {
      latestByField[adjustment.field] = adjustment;
    }
  }
  return [
    for (final field in ProposalAdjustmentField.values)
      ?latestByField[field]?.suggestion,
  ];
}
