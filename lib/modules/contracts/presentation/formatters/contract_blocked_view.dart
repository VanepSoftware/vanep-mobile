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

enum ContractBlockedCase {
  yourEmailInvalid,
  otherPartyPending,
  sendFailedTechnical,
  documentFailed,
  signingUnavailable,
}

enum ContractBlockedBannerTone { attention, info }

enum ContractBlockedLineMark { done, current, failed, upcoming }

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

class ContractBlockedLineView extends Equatable {
  const ContractBlockedLineView({
    required this.label,
    required this.mark,
    this.detail,
    this.isEmphasized = false,
  });

  final String label;

  final ContractBlockedLineMark mark;

  final String? detail;

  final bool isEmphasized;

  @override
  List<Object?> get props => [label, mark, detail, isEmphasized];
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

  final List<ContractBlockedLineView> lines;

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
  if (signature == null || contract.status != ContractStatus.awaitingSignatures) {
    return null;
  }
  final availability = contract.document?.availability;
  if (availability == ContractDocumentAvailability.failed ||
      availability == ContractDocumentAvailability.unknown) {
    return ContractBlockedCase.documentFailed;
  }
  if (signature.status == SignatureStatus.sendFailed) {
    return switch (signatureSendFailureScopeOf(signature, viewer)) {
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
  String? viewerEmail,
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
        message: yourEmailBannerMessageOf(l10n, viewerEmail),
      ),
      timelineTitle: l10n.contractBlockedHowToResolveTitle,
      lines: [
        ContractBlockedLineView(
          label: l10n.contractCancelledStepAccepted,
          mark: ContractBlockedLineMark.done,
          detail: acceptedDetail,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepUpdateEmail,
          mark: ContractBlockedLineMark.current,
          isEmphasized: true,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepContactSupport,
          mark: ContractBlockedLineMark.upcoming,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepSignContract,
          mark: ContractBlockedLineMark.upcoming,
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
        ContractBlockedLineView(
          label: l10n.contractCancelledStepAccepted,
          mark: ContractBlockedLineMark.done,
          detail: acceptedDetail,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepOtherPartyFix,
          mark: ContractBlockedLineMark.current,
          isEmphasized: true,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepSignContract,
          mark: ContractBlockedLineMark.upcoming,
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
        ContractBlockedLineView(
          label: l10n.contractCancelledStepAccepted,
          mark: ContractBlockedLineMark.done,
          detail: acceptedDetail,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepReleaseSigning,
          mark: ContractBlockedLineMark.current,
          isEmphasized: true,
        ),
        ContractBlockedLineView(
          label: viewer == ContractViewer.client
              ? l10n.contractCancelledStepYourSignature
              : l10n.contractCancelledStepClientSignature,
          mark: ContractBlockedLineMark.upcoming,
        ),
        ContractBlockedLineView(
          label: viewer == ContractViewer.client
              ? l10n.contractCancelledStepDriverSignature
              : l10n.contractCancelledStepYourSignature,
          mark: ContractBlockedLineMark.upcoming,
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
        ContractBlockedLineView(
          label: l10n.contractCancelledStepAccepted,
          mark: ContractBlockedLineMark.done,
          detail: acceptedDetail,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepPrepareContract,
          mark: ContractBlockedLineMark.failed,
          isEmphasized: true,
        ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepSignContract,
          mark: ContractBlockedLineMark.upcoming,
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
        ContractBlockedLineView(
          label: l10n.contractCancelledStepAccepted,
          mark: ContractBlockedLineMark.done,
          detail: acceptedDetail,
        ),
        if (clientSignedAt != null)
          ContractBlockedLineView(
            label: viewer == ContractViewer.client
                ? l10n.contractCancelledStepYourSignature
                : l10n.contractCancelledStepClientSignature,
            mark: ContractBlockedLineMark.done,
            detail: formatDayAndTime(l10n, clientSignedAt),
          )
        else
          ContractBlockedLineView(
            label: l10n.contractBlockedStepContractPrepared,
            mark: ContractBlockedLineMark.done,
            detail: preparedDetail,
          ),
        ContractBlockedLineView(
          label: l10n.contractBlockedStepAwaitingRelease,
          mark: ContractBlockedLineMark.current,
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

String yourEmailBannerMessageOf(AppLocalizations l10n, String? viewerEmail) {
  final trimmed = viewerEmail?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return l10n.contractBlockedYourEmailBannerFallbackMessage;
  }
  return l10n.contractBlockedYourEmailBannerMessage(trimmed);
}
