import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';

// The reason as the person who refuses says it.
String refusalReasonLabelOf(
  AppLocalizations l10n,
  ContractRefusalReason reason,
) {
  return switch (reason) {
    ContractRefusalReason.foundAnotherTransport =>
      l10n.contractRefusalReasonFoundAnotherTransport,
    ContractRefusalReason.noLongerNeeded =>
      l10n.contractRefusalReasonNoLongerNeeded,
    ContractRefusalReason.disagreeWithTerms =>
      l10n.contractRefusalReasonDisagreeWithTerms,
    ContractRefusalReason.noSeats => l10n.contractRefusalReasonNoSeats,
    ContractRefusalReason.cannotServeRoute =>
      l10n.contractRefusalReasonCannotServeRoute,
    ContractRefusalReason.wrongContractData =>
      l10n.contractRefusalReasonWrongContractData,
    ContractRefusalReason.other => l10n.contractRefusalReasonOther,
  };
}

// The reason as the other party reads it ("encontrou outro transporte"), the
// same words the back's notice uses. "Other" has none.
String? refusalReasonVoiceOf(
  AppLocalizations l10n,
  ContractRefusalReason reason,
) {
  return switch (reason) {
    ContractRefusalReason.foundAnotherTransport =>
      l10n.contractRefusalVoiceFoundAnotherTransport,
    ContractRefusalReason.noLongerNeeded =>
      l10n.contractRefusalVoiceNoLongerNeeded,
    ContractRefusalReason.disagreeWithTerms =>
      l10n.contractRefusalVoiceDisagreeWithTerms,
    ContractRefusalReason.noSeats => l10n.contractRefusalVoiceNoSeats,
    ContractRefusalReason.cannotServeRoute =>
      l10n.contractRefusalVoiceCannotServeRoute,
    ContractRefusalReason.wrongContractData =>
      l10n.contractRefusalVoiceWrongContractData,
    ContractRefusalReason.other => null,
  };
}

String capitalizedFirst(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';
