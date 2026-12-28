import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';

class DriverProposalDetail extends Equatable {
  const DriverProposalDetail({
    required this.request,
    required this.proposal,
    this.versions = const [],
  });

  final DriverServiceRequest request;

  final Proposal proposal;

  final List<Proposal> versions;

  bool get isOpen => proposal.status == ProposalStatus.sent;

  ProposalAdjustment? get pendingAdjustment =>
      pendingAdjustmentsOf(proposal).lastOrNull;

  DriverProposalDetail replacing(Proposal updated) {
    return DriverProposalDetail(
      request: request,
      proposal: updated,
      versions: [
        for (final version in versions)
          version.token == updated.token ? updated : version,
      ],
    );
  }

  List<NegotiationEvent> get history =>
      buildNegotiationHistory(request, versions);

  @override
  List<Object?> get props => [request, proposal, versions];
}
