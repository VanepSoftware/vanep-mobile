import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

// Where the negotiation is for the family. It decides what the request page
// and the proposal page show.
enum NegotiationStage {
  waitingForDriver,
  answered,
  proposalOpen,
  oldVersion,
  accepted,
  declinedByFamily,
  proposalExpired,
  requestExpired,
  cancelledByFamily,
  endedByDriver,
  contractedElsewhere;

  // The family can still look at the proposals of other drivers.
  bool get offersOtherProposals =>
      this == requestExpired || this == endedByDriver;
}

NegotiationStage negotiationStageOf(
  ServiceRequest request,
  Proposal? proposal,
) {
  return switch (proposal?.status) {
    null => stageOfRequest(request),
    ProposalStatus.superseded => NegotiationStage.oldVersion,
    ProposalStatus.accepted => NegotiationStage.accepted,
    ProposalStatus.declined => NegotiationStage.declinedByFamily,
    ProposalStatus.expired => NegotiationStage.proposalExpired,
    ProposalStatus.sent => switch (request.status) {
      ServiceRequestStatus.withdrawn ||
      ServiceRequestStatus.declined => stageOfRequest(request),
      _ => NegotiationStage.proposalOpen,
    },
    ProposalStatus.withdrawn =>
      request.status == ServiceRequestStatus.withdrawn
          ? stageOfRequest(request)
          : NegotiationStage.endedByDriver,
  };
}

NegotiationStage stageOfRequest(ServiceRequest request) {
  return switch (request.status) {
    ServiceRequestStatus.open => NegotiationStage.waitingForDriver,
    ServiceRequestStatus.answered ||
    ServiceRequestStatus.converted => NegotiationStage.answered,
    ServiceRequestStatus.declined => NegotiationStage.endedByDriver,
    ServiceRequestStatus.expired => NegotiationStage.requestExpired,
    ServiceRequestStatus.withdrawn => switch (requestClosureOf(request)) {
      RequestClosure.contractedElsewhere =>
        NegotiationStage.contractedElsewhere,
      _ => NegotiationStage.cancelledByFamily,
    },
  };
}
