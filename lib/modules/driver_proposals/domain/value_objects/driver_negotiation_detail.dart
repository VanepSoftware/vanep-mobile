import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

enum DriverNegotiationStage {
  open,
  waitingForFamily,
  adjustmentRequested,
  accepted,
  proposalExpired,
  proposalDeclined,
  declinedByDriver,
  requestExpired,
  contractedElsewhere,
  cancelledByFamily;

  bool get isClosed => switch (this) {
    declinedByDriver ||
    proposalDeclined ||
    requestExpired ||
    contractedElsewhere ||
    cancelledByFamily => true,
    open ||
    waitingForFamily ||
    adjustmentRequested ||
    accepted ||
    proposalExpired => false,
  };
}

// A request and every proposal already sent for it.
class DriverNegotiationDetail extends Equatable {
  const DriverNegotiationDetail({
    required this.request,
    this.versions = const [],
  });

  final DriverServiceRequest request;

  final List<Proposal> versions;

  Proposal? get latestProposal {
    Proposal? latest;
    for (final proposal in versions) {
      if (latest == null || proposal.version > latest.version) {
        latest = proposal;
      }
    }
    return latest;
  }

  List<ProposalAdjustment> get pendingAdjustments {
    final proposal = latestProposal;
    return proposal == null ? const [] : pendingAdjustmentsOf(proposal);
  }

  bool get takesProposals => request.status == ServiceRequestStatus.open;

  DriverNegotiationStage get stage {
    final proposalStatus = latestProposal?.status;
    return switch (request.status) {
      // An expired proposal opens the request again.
      ServiceRequestStatus.open || ServiceRequestStatus.expired
          when proposalStatus == ProposalStatus.expired =>
        DriverNegotiationStage.proposalExpired,
      ServiceRequestStatus.open => DriverNegotiationStage.open,
      ServiceRequestStatus.expired => DriverNegotiationStage.requestExpired,
      ServiceRequestStatus.answered when pendingAdjustments.isNotEmpty =>
        DriverNegotiationStage.adjustmentRequested,
      ServiceRequestStatus.answered => DriverNegotiationStage.waitingForFamily,
      ServiceRequestStatus.converted => DriverNegotiationStage.accepted,
      ServiceRequestStatus.declined => DriverNegotiationStage.declinedByDriver,
      ServiceRequestStatus.withdrawn
          when proposalStatus == ProposalStatus.declined =>
        DriverNegotiationStage.proposalDeclined,
      ServiceRequestStatus.withdrawn => switch (requestClosureOf(request)) {
        RequestClosure.contractedElsewhere =>
          DriverNegotiationStage.contractedElsewhere,
        _ => DriverNegotiationStage.cancelledByFamily,
      },
    };
  }

  DriverNegotiationDetail replacingVersion(Proposal updated) {
    return DriverNegotiationDetail(
      request: request,
      versions: [
        for (final version in versions)
          version.token == updated.token ? updated : version,
      ],
    );
  }

  List<NegotiationEvent> get history =>
      buildNegotiationHistory(request, versions);

  @override
  List<Object?> get props => [request, versions];
}
