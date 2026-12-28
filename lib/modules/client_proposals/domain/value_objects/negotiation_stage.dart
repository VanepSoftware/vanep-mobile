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
  Proposal? proposal, {
  required DateTime now,
}) {
  if (proposal == null) return stageOfRequest(request);
  return switch (proposal.status) {
    ProposalStatus.superseded => NegotiationStage.oldVersion,
    ProposalStatus.accepted => NegotiationStage.accepted,
    ProposalStatus.declined =>
      isDeclinedByFamily(proposal)
          ? NegotiationStage.declinedByFamily
          : stageOfRequest(request),
    ProposalStatus.sent || ProposalStatus.expired => switch (request.status) {
      ServiceRequestStatus.withdrawn ||
      ServiceRequestStatus.declined => stageOfRequest(request),
      _ when hasNewerProposal(request, proposal) => NegotiationStage.oldVersion,
      // The API takes some time to expire a proposal past its validity.
      _
          when proposal.status == ProposalStatus.expired ||
              !proposal.validUntil.isAfter(now) =>
        NegotiationStage.proposalExpired,
      _ => NegotiationStage.proposalOpen,
    },
    ProposalStatus.withdrawn => switch (request.status) {
      ServiceRequestStatus.withdrawn ||
      ServiceRequestStatus.expired => stageOfRequest(request),
      _ => NegotiationStage.endedByDriver,
    },
  };
}

bool hasNewerProposal(ServiceRequest request, Proposal proposal) {
  final current = request.currentProposal;
  return current != null && current.version > proposal.version;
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
