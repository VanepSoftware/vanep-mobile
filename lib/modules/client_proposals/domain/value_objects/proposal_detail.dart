import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

class ProposalDetail extends Equatable {
  const ProposalDetail({
    required this.request,
    this.proposal,
    this.versions = const [],
    this.otherProposals = const [],
  });

  final ClientServiceRequest request;

  final Proposal? proposal;

  final List<Proposal> versions;

  // The open proposals of other drivers, for a negotiation that ended without
  // a contract.
  final List<ClientServiceRequest> otherProposals;

  NegotiationStage get stage => negotiationStageOf(request, proposal);

  @override
  List<Object?> get props => [request, proposal, versions, otherProposals];
}
