import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

enum ContractTimelineStepState { done, current, upcoming, skipped, failed }

class ContractTimelineLineView extends Equatable {
  const ContractTimelineLineView({
    required this.label,
    required this.state,
    this.detail,
    this.isEmphasized = false,
  });

  final String label;

  final ContractTimelineStepState state;

  final String? detail;

  final bool isEmphasized;

  @override
  List<Object?> get props => [label, state, detail, isEmphasized];
}

ContractViewer otherPartyOf(ContractViewer viewer) =>
    viewer == ContractViewer.client
    ? ContractViewer.driver
    : ContractViewer.client;

String partyNameOf(Contract contract, ContractViewer party) =>
    party == ContractViewer.client ? contract.clientName : contract.driverName;

DateTime? signedAtOf(ContractSignature signature, ContractViewer party) =>
    party == ContractViewer.client
    ? signature.clientSignedAt
    : signature.driverSignedAt;

String timelineSignatureStepLabelOf(
  AppLocalizations l10n, {
  required ContractViewer party,
  required ContractViewer viewer,
}) {
  if (party == viewer) return l10n.contractTimelineStepYourSignature;
  return party == ContractViewer.driver
      ? l10n.contractTimelineStepDriverSignature
      : l10n.contractTimelineStepClientSignature;
}
