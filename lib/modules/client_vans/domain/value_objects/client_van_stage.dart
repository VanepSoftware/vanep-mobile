import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

enum ClientVanStage {
  negotiating,
  preparing,
  // The contract cannot be signed yet and the family cannot fix it.
  blocked,
  emailProblem,
  yourSignature,
  deadlinePassed,
  driverSignature,
  finishing,
  upcoming,
  inForce,
  suspended,
  closed,
}

ClientVanStage clientVanStageOf(ClientVan van, DateTime now) {
  final contract = van.contract;
  if (contract == null) return ClientVanStage.negotiating;
  return switch (contract.status) {
    ContractStatus.awaitingSignatures => signingStageOf(contract, now),
    ContractStatus.suspended => ClientVanStage.suspended,
    ContractStatus.signed || ContractStatus.active =>
      contractPhaseOf(
                status: contract.status,
                startsOn: contract.startsOn,
                today: now,
              ) ==
              ContractPhase.upcoming
          ? ClientVanStage.upcoming
          : ClientVanStage.inForce,
    _ => isClosedVan(van) ? ClientVanStage.closed : ClientVanStage.negotiating,
  };
}

ClientVanStage signingStageOf(Contract contract, DateTime now) {
  final signature = contract.signature;
  if (signature == null) return ClientVanStage.preparing;
  final availability = contract.document?.availability;
  if (availability == ContractDocumentAvailability.failed ||
      availability == ContractDocumentAvailability.unknown) {
    return ClientVanStage.blocked;
  }
  if (hasTurnDeadlinePassed(signature, now)) {
    return ClientVanStage.deadlinePassed;
  }
  return switch (signature.status) {
    SignatureStatus.awaitingClient => ClientVanStage.yourSignature,
    SignatureStatus.awaitingDriver => ClientVanStage.driverSignature,
    SignatureStatus.finishing ||
    SignatureStatus.signed => ClientVanStage.finishing,
    SignatureStatus.sendFailed =>
      signatureSendFailureScopeOf(signature, ContractViewer.client) ==
              SignatureSendFailureScope.viewerEmail
          ? ClientVanStage.emailProblem
          : ClientVanStage.blocked,
    SignatureStatus.notSent ||
    SignatureStatus.cancelled ||
    null => ClientVanStage.preparing,
  };
}

// What only the family can solve.
bool needsFamilyAction(ClientVanStage stage) {
  return stage == ClientVanStage.yourSignature ||
      stage == ClientVanStage.emailProblem;
}
