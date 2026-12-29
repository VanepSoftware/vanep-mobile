import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_contract.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

enum ClientTurn {
  requestSent,
  proposalReceived,
  adjustmentRequested,
  awaitingSignature,
  accepted,
  contractCancelled,
  declinedByDriver,
  closedByClient,
  contractedElsewhere,
  expired;

  bool get isClientsTurn => this == proposalReceived;

  bool get isWaitingForDriver =>
      this == requestSent || this == adjustmentRequested;

  bool get isClosed =>
      !isClientsTurn && !isWaitingForDriver && this != awaitingSignature;
}

enum DriverTurn {
  newRequest,
  adjustmentRequested,
  waitingForFamily,
  closed;

  bool get isDriversTurn => this == newRequest || this == adjustmentRequested;
}

// Why a withdrawn request ended: the family signed with another driver, or
// cancelled it. A request without a reason was cancelled by the family.
enum RequestClosure { contractedElsewhere, cancelledByFamily }

RequestClosure? requestClosureOf(ServiceRequest request) {
  if (request.status != ServiceRequestStatus.withdrawn) return null;
  return request.withdrawalReason ==
          ServiceRequestWithdrawalReason.contractedElsewhere
      ? RequestClosure.contractedElsewhere
      : RequestClosure.cancelledByFamily;
}

// Cancelling the request also closes its proposal as declined, but only a
// decline has a reason.
bool isDeclinedByFamily(Proposal proposal) {
  return proposal.status == ProposalStatus.declined &&
      proposal.declineReason != null;
}

bool isAdjustmentPending(ServiceRequest request) {
  return request.currentProposal?.pendingAdjustments.isNotEmpty ?? false;
}

ClientTurn clientTurnOf(ServiceRequest request) {
  return switch (request.status) {
    ServiceRequestStatus.open => ClientTurn.requestSent,
    ServiceRequestStatus.answered when isAdjustmentPending(request) =>
      ClientTurn.adjustmentRequested,
    ServiceRequestStatus.answered => ClientTurn.proposalReceived,
    ServiceRequestStatus.converted => clientTurnOfContract(
      request.currentProposal?.contract,
    ),
    ServiceRequestStatus.declined => ClientTurn.declinedByDriver,
    ServiceRequestStatus.withdrawn => switch (requestClosureOf(request)) {
      RequestClosure.contractedElsewhere => ClientTurn.contractedElsewhere,
      _ => ClientTurn.closedByClient,
    },
    ServiceRequestStatus.expired => ClientTurn.expired,
  };
}

ClientTurn clientTurnOfContract(ProposalContract? contract) {
  return switch (contract?.status) {
    ContractStatus.awaitingSignatures => ClientTurn.awaitingSignature,
    ContractStatus.cancelled
        when contract?.cancelReason ==
            ContractCancelReason.contractedElsewhere =>
      ClientTurn.contractedElsewhere,
    ContractStatus.cancelled => ClientTurn.contractCancelled,
    _ => ClientTurn.accepted,
  };
}

DriverTurn driverTurnOf(ServiceRequest request) {
  return switch (request.status) {
    ServiceRequestStatus.open => DriverTurn.newRequest,
    ServiceRequestStatus.answered when isAdjustmentPending(request) =>
      DriverTurn.adjustmentRequested,
    ServiceRequestStatus.answered => DriverTurn.waitingForFamily,
    ServiceRequestStatus.converted ||
    ServiceRequestStatus.declined ||
    ServiceRequestStatus.withdrawn ||
    ServiceRequestStatus.expired => DriverTurn.closed,
  };
}
