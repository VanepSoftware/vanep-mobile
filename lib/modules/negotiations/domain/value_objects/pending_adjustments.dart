import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';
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
