import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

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

// What a refusal causes; the words of "Outro" never reach the other party.
String refusalSubtitleOf(
  AppLocalizations l10n,
  ContractViewer viewer,
  ContractRefusalReason? reason,
) {
  final isOther = reason == ContractRefusalReason.other;
  return switch (viewer) {
    ContractViewer.client =>
      isOther
          ? l10n.contractRefusalSubtitleDriverOther
          : l10n.contractRefusalSubtitleDriver,
    ContractViewer.driver =>
      isOther
          ? l10n.contractRefusalSubtitleClientOther
          : l10n.contractRefusalSubtitleClient,
  };
}
