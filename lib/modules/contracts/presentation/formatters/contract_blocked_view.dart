import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';

enum ContractBlockedCase {
  yourEmailInvalid,
  otherPartyPending,
  sendFailedTechnical,
  documentFailed,
  signingUnavailable,
}

enum ContractBlockedBannerTone { attention, info }

enum ContractBlockedAction { openPersonalData, talkToVanep, refresh }

class ContractBlockedBannerView extends Equatable {
  const ContractBlockedBannerView({
    required this.tone,
    required this.title,
    required this.message,
  });

  final ContractBlockedBannerTone tone;

  final String title;

  final String message;

  @override
  List<Object?> get props => [tone, title, message];
}

class ContractBlockedView extends Equatable {
  const ContractBlockedView({
    required this.blockedCase,
    required this.title,
    required this.subtitle,
    required this.timelineTitle,
    required this.lines,
    required this.showsRefuse,
    required this.actions,
    this.banner,
  });

  final ContractBlockedCase blockedCase;

  final String title;

  final String subtitle;

  final ContractBlockedBannerView? banner;

  final String timelineTitle;

  final List<ContractTimelineLineView> lines;

  final bool showsRefuse;

  final List<ContractBlockedAction> actions;

  @override
  List<Object?> get props => [
    blockedCase,
    title,
    subtitle,
    banner,
    timelineTitle,
    lines,
    showsRefuse,
    actions,
  ];
}

ContractBlockedCase? contractBlockedCaseOf({
  required Contract contract,
  required ContractViewer viewer,
  required ContractSigningPhase signingPhase,
}) {
  final signature = contract.signature;
  if (signature == null ||
      contract.status != ContractStatus.awaitingSignatures) {
    return null;
  }
  final availability = contract.document?.availability;
  if (availability == ContractDocumentAvailability.failed ||
      availability == ContractDocumentAvailability.unknown) {
    return ContractBlockedCase.documentFailed;
  }
  if (signatureSendFailureScopeOf(signature, viewer) case final scope?) {
    return switch (scope) {
      SignatureSendFailureScope.viewerEmail =>
        ContractBlockedCase.yourEmailInvalid,
      SignatureSendFailureScope.otherParty =>
        ContractBlockedCase.otherPartyPending,
      SignatureSendFailureScope.technical =>
        ContractBlockedCase.sendFailedTechnical,
    };
  }
  final canBeUnavailable = switch (signature.status) {
    SignatureStatus.notSent ||
    SignatureStatus.awaitingClient ||
    SignatureStatus.awaitingDriver => true,
    _ => false,
  };
  if (canBeUnavailable &&
      signingPhase == ContractSigningPhase.signingUnavailable) {
    return ContractBlockedCase.signingUnavailable;
  }
  return null;
}

ContractBlockedView? contractBlockedViewOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractViewer viewer,
  required ContractSigningPhase signingPhase,
}) {
  final signature = contract.signature;
  final blockedCase = contractBlockedCaseOf(
    contract: contract,
    viewer: viewer,
    signingPhase: signingPhase,
  );
  if (blockedCase == null || signature == null) return null;
  final acceptedDetail = formatDayAndTime(l10n, contract.createdAt);
  final document = contract.document;
  final preparedDetail = document == null
      ? null
      : formatDayAndTime(l10n, document.generatedAt);
  final clientSignedAt = signature.clientSignedAt;
  final showsRefuse =
      blockedCase != ContractBlockedCase.documentFailed &&
      blockedCase != ContractBlockedCase.signingUnavailable &&
      canViewerRefuse(signature, viewer);

  return switch (blockedCase) {
    ContractBlockedCase.yourEmailInvalid => ContractBlockedView(
      blockedCase: blockedCase,
      title: l10n.contractBlockedSendFailedTitle,
      subtitle: l10n.contractBlockedYourEmailSubtitle,
      banner: ContractBlockedBannerView(
        tone: ContractBlockedBannerTone.attention,
        title: l10n.contractBlockedYourEmailBannerTitle,
        message: l10n.contractBlockedYourEmailBannerMessage,
      ),
      timelineTitle: l10n.contractBlockedHowToResolveTitle,
      lines: [
        ContractTimelineLineView(
          label: l10n.contractTimelineStepAccepted,
          state: ContractTimelineStepState.done,
          detail: acceptedDetail,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepUpdateEmail,
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepContactSupport,
          state: ContractTimelineStepState.upcoming,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepSignContract,
          state: ContractTimelineStepState.upcoming,
        ),
      ],
      showsRefuse: showsRefuse,
      actions: const [
        ContractBlockedAction.openPersonalData,
        ContractBlockedAction.talkToVanep,
      ],
    ),
    ContractBlockedCase.otherPartyPending => ContractBlockedView(
      blockedCase: blockedCase,
      title: l10n.contractBlockedOtherPartyTitle,
      subtitle: l10n.contractBlockedOtherPartySubtitle,
      banner: ContractBlockedBannerView(
        tone: ContractBlockedBannerTone.info,
        title: l10n.contractBlockedOtherPartyBannerTitle,
        message: l10n.contractBlockedOtherPartyBannerMessage,
      ),
      timelineTitle: l10n.contractBlockedProgressTitle,
      lines: [
        ContractTimelineLineView(
          label: l10n.contractTimelineStepAccepted,
          state: ContractTimelineStepState.done,
          detail: acceptedDetail,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepOtherPartyFix,
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepSignContract,
          state: ContractTimelineStepState.upcoming,
        ),
      ],
      showsRefuse: showsRefuse,
      actions: const [
        ContractBlockedAction.refresh,
        ContractBlockedAction.talkToVanep,
      ],
    ),
    ContractBlockedCase.sendFailedTechnical => ContractBlockedView(
      blockedCase: blockedCase,
      title: l10n.contractBlockedSendFailedTitle,
      subtitle: l10n.contractBlockedTechnicalSubtitle,
      banner: ContractBlockedBannerView(
        tone: ContractBlockedBannerTone.info,
        title: l10n.contractBlockedTechnicalBannerTitle,
        message: l10n.contractBlockedTechnicalBannerMessage,
      ),
      timelineTitle: l10n.contractBlockedProgressTitle,
      lines: [
        ContractTimelineLineView(
          label: l10n.contractTimelineStepAccepted,
          state: ContractTimelineStepState.done,
          detail: acceptedDetail,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepReleaseSigning,
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
        ContractTimelineLineView(
          label: timelineSignatureStepLabelOf(
            l10n,
            party: ContractViewer.client,
            viewer: viewer,
          ),
          state: ContractTimelineStepState.upcoming,
        ),
        ContractTimelineLineView(
          label: timelineSignatureStepLabelOf(
            l10n,
            party: ContractViewer.driver,
            viewer: viewer,
          ),
          state: ContractTimelineStepState.upcoming,
        ),
      ],
      showsRefuse: showsRefuse,
      actions: const [
        ContractBlockedAction.refresh,
        ContractBlockedAction.talkToVanep,
      ],
    ),
    ContractBlockedCase.documentFailed => ContractBlockedView(
      blockedCase: blockedCase,
      title: l10n.contractBlockedDocumentFailedTitle,
      subtitle: l10n.contractBlockedDocumentFailedSubtitle,
      banner: ContractBlockedBannerView(
        tone: ContractBlockedBannerTone.attention,
        title: l10n.contractBlockedDocumentFailedBannerTitle,
        message: l10n.contractBlockedDocumentFailedBannerMessage,
      ),
      timelineTitle: l10n.contractBlockedProgressTitle,
      lines: [
        ContractTimelineLineView(
          label: l10n.contractTimelineStepAccepted,
          state: ContractTimelineStepState.done,
          detail: acceptedDetail,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepPrepareContract,
          state: ContractTimelineStepState.failed,
          isEmphasized: true,
        ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepSignContract,
          state: ContractTimelineStepState.upcoming,
        ),
      ],
      showsRefuse: false,
      actions: const [
        ContractBlockedAction.refresh,
        ContractBlockedAction.talkToVanep,
      ],
    ),
    ContractBlockedCase.signingUnavailable => ContractBlockedView(
      blockedCase: blockedCase,
      title: l10n.contractBlockedUnavailableTitle,
      subtitle: l10n.contractBlockedUnavailableSubtitle,
      timelineTitle: l10n.contractBlockedProgressTitle,
      lines: [
        ContractTimelineLineView(
          label: l10n.contractTimelineStepAccepted,
          state: ContractTimelineStepState.done,
          detail: acceptedDetail,
        ),
        if (clientSignedAt != null)
          ContractTimelineLineView(
            label: timelineSignatureStepLabelOf(
              l10n,
              party: ContractViewer.client,
              viewer: viewer,
            ),
            state: ContractTimelineStepState.done,
            detail: formatDayAndTime(l10n, clientSignedAt),
          )
        else
          ContractTimelineLineView(
            label: l10n.contractBlockedStepContractPrepared,
            state: ContractTimelineStepState.done,
            detail: preparedDetail,
          ),
        ContractTimelineLineView(
          label: l10n.contractBlockedStepAwaitingRelease,
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
      ],
      showsRefuse: false,
      actions: const [
        ContractBlockedAction.refresh,
        ContractBlockedAction.talkToVanep,
      ],
    ),
  };
}
