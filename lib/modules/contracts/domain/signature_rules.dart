import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

enum SignatureSendFailureScope { viewerEmail, otherParty, technical }

ContractViewer? signatureTurnOf(ContractSignature signature) =>
    signatureTurnOfStatus(signature.status);

ContractViewer? signatureTurnOfStatus(SignatureStatus? status) {
  return switch (status) {
    SignatureStatus.awaitingClient => ContractViewer.client,
    SignatureStatus.awaitingDriver => ContractViewer.driver,
    _ => null,
  };
}

bool isViewerTurn(ContractSignature signature, ContractViewer viewer) =>
    signatureTurnOf(signature) == viewer;

bool hasSignatureSendFailed(ContractSignature? signature) =>
    signature?.status == SignatureStatus.sendFailed;

SignatureSendFailureScope? signatureSendFailureScopeOf(
  ContractSignature signature,
  ContractViewer viewer,
) {
  if (signature.status != SignatureStatus.sendFailed) return null;
  return switch (signature.sendFailureCode) {
    SignatureSendFailureCode.invalidClientEmail =>
      viewer == ContractViewer.client
          ? SignatureSendFailureScope.viewerEmail
          : SignatureSendFailureScope.otherParty,
    SignatureSendFailureCode.invalidDriverEmail =>
      viewer == ContractViewer.driver
          ? SignatureSendFailureScope.viewerEmail
          : SignatureSendFailureScope.otherParty,
    SignatureSendFailureCode.invalidSignerEmail =>
      SignatureSendFailureScope.viewerEmail,
    SignatureSendFailureCode.unknown ||
    null => SignatureSendFailureScope.technical,
  };
}

bool hasViewerSigned(ContractSignature signature, ContractViewer viewer) {
  return switch (viewer) {
    ContractViewer.client => signature.clientSignedAt != null,
    ContractViewer.driver => signature.driverSignedAt != null,
  };
}

// The back cancels a missed deadline in its next sweep (every minute, after
// asking the signing service), so for a while the contract still awaits.
bool hasTurnDeadlinePassed(ContractSignature signature, DateTime now) {
  final deadline = signature.deadlineAt;
  return signatureTurnOf(signature) != null &&
      deadline != null &&
      !now.isBefore(deadline);
}

// The driver may refuse before their turn, so a waiting driver can free the
// family from signing for nothing.
bool canViewerRefuse(ContractSignature signature, ContractViewer viewer) {
  final isOpen = switch (signature.status) {
    SignatureStatus.notSent ||
    SignatureStatus.sendFailed ||
    SignatureStatus.awaitingClient ||
    SignatureStatus.awaitingDriver => true,
    _ => false,
  };
  return isOpen && !hasViewerSigned(signature, viewer);
}

ContractViewer? refusingParty(ContractSignature signature) {
  return switch (signature.cancelReason) {
    ContractCancelReason.clientRefused => ContractViewer.client,
    ContractCancelReason.driverRefused => ContractViewer.driver,
    _ => null,
  };
}

ContractViewer? missedDeadlineParty(ContractSignature signature) {
  if (signature.cancelReason != ContractCancelReason.signatureExpired) {
    return null;
  }
  return signature.clientSignedAt == null
      ? ContractViewer.client
      : ContractViewer.driver;
}

// The back normally refuses an admin cancellation while both signatures are
// being finished, so both signatures with ADMIN_CANCELLED mean a contract that
// was signed. When the signing service lost the document it lets it through,
// and that contract may have no signed PDF.
bool wasCancelledAfterSigning(ContractSignature signature) {
  return signature.cancelReason == ContractCancelReason.adminCancelled &&
      signature.clientSignedAt != null &&
      signature.driverSignedAt != null;
}
