import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';

// The reason as the person who refuses says it (D16).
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
