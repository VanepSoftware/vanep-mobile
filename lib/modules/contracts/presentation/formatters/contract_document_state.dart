import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';

// Where the back is with the contract PDF, as the app shows it.
enum ContractDocumentView { none, ready, generating, slow, unavailable }

ContractDocumentView contractDocumentViewOf(
  ContractDocumentInfo? document, {
  required bool isSlow,
}) {
  return switch (document?.availability) {
    null => ContractDocumentView.none,
    ContractDocumentAvailability.ready => ContractDocumentView.ready,
    ContractDocumentAvailability.pending =>
      isSlow ? ContractDocumentView.slow : ContractDocumentView.generating,
    ContractDocumentAvailability.failed ||
    ContractDocumentAvailability.unknown => ContractDocumentView.unavailable,
  };
}
