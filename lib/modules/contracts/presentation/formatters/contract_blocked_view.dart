import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

enum ContractBlockedCase {
  yourEmailInvalid,
  otherPartyPending,
  sendFailedTechnical,
  documentFailed,
  signingUnavailable,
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

ContractPageView blockedPageViewOf(
  ContractPageInput input,
  ContractBlockedCase blockedCase,
) {
  final contract = input.contract;
  final signature = contract.signature;
  final canRefuse = switch (blockedCase) {
    ContractBlockedCase.documentFailed ||
    ContractBlockedCase.signingUnavailable => false,
    _ => signature != null && canViewerRefuse(signature, input.viewer),
  };
  final (hero, banner) = blockedTextsOf(input, blockedCase);
  return ContractPageView(
    isClosable: true,
    hero: hero,
    banner: banner,
    timeline: blockedTimelineOf(input, blockedCase),
    rows: [?pdfRowOf(input.l10n, contract)],
    closing: canRefuse ? ContractAction.refuse : null,
    footer: ContractFooterView(
      primary: blockedCase == ContractBlockedCase.yourEmailInvalid
          ? ContractAction.openPersonalData
          : ContractAction.refresh,
      secondary: ContractAction.talkToSupport,
    ),
  );
}

(ContractHeroView, ContractBannerView) blockedTextsOf(
  ContractPageInput input,
  ContractBlockedCase blockedCase,
) {
  final l10n = input.l10n;
  return switch (blockedCase) {
    ContractBlockedCase.yourEmailInvalid => (
      ContractHeroView(
        illustration: VanepIllustrationAsset.emailProblem,
        title: l10n.contractBlockedYourEmailTitle,
      ),
      ContractBannerView(
        tone: VanepNoticeTone.attention,
        title: l10n.contractBlockedYourEmailBannerTitle,
        message: l10n.contractBlockedYourEmailBannerMessage,
      ),
    ),
    ContractBlockedCase.otherPartyPending => (
      ContractHeroView(
        illustration: VanepIllustrationAsset.driverUnderReview,
        title: l10n.contractBlockedOtherPartyTitle,
      ),
      ContractBannerView(
        tone: VanepNoticeTone.info,
        title: input.isClient
            ? l10n.contractBlockedDriverPendingTitle
            : l10n.contractBlockedClientPendingTitle,
        message: input.isClient
            ? l10n.contractBlockedDriverPendingMessage
            : l10n.contractBlockedClientPendingMessage,
      ),
    ),
    ContractBlockedCase.sendFailedTechnical => (
      ContractHeroView(
        illustration: VanepIllustrationAsset.contractProblem,
        title: l10n.contractBlockedNotSentTitle,
      ),
      ContractBannerView(
        tone: VanepNoticeTone.info,
        title: l10n.contractBlockedTeamSolvingTitle,
        message: l10n.contractBlockedNotSentMessage,
      ),
    ),
    ContractBlockedCase.documentFailed => (
      ContractHeroView(
        illustration: VanepIllustrationAsset.contractProblem,
        title: l10n.contractBlockedNotGeneratedTitle,
      ),
      ContractBannerView(
        tone: VanepNoticeTone.attention,
        title: l10n.contractBlockedTeamSolvingTitle,
        message: l10n.contractBlockedNotGeneratedMessage,
      ),
    ),
    ContractBlockedCase.signingUnavailable => (
      ContractHeroView(
        illustration: VanepIllustrationAsset.signatureUnavailable,
        title: l10n.contractBlockedUnavailableTitle,
      ),
      ContractBannerView(
        tone: VanepNoticeTone.attention,
        title: l10n.contractBlockedUnavailableBannerTitle,
        message: l10n.contractBlockedUnavailableBannerMessage,
      ),
    ),
  };
}

// What already happened, what is holding the contract, and who still signs.
List<VanepTimelineEntry> blockedTimelineOf(
  ContractPageInput input,
  ContractBlockedCase blockedCase,
) {
  final l10n = input.l10n;
  final contract = input.contract;
  final generatedAt = contract.document?.generatedAt;
  return [
    acceptedStepOf(l10n, contract),
    if (blockedCase == ContractBlockedCase.signingUnavailable &&
        contract.signature?.clientSignedAt == null &&
        generatedAt != null)
      VanepTimelineEntry(
        label: l10n.contractStepReady,
        date: formatDayAndMonth(l10n, generatedAt),
        state: VanepTimelineState.done,
      ),
    for (final party in ContractViewer.values)
      if (signedAtOf(contract, party) case final signedAt?)
        signedStepOf(
          l10n,
          party: party,
          viewer: input.viewer,
          signedAt: signedAt,
        ),
    VanepTimelineEntry(
      label: switch (blockedCase) {
        ContractBlockedCase.yourEmailInvalid => l10n.contractStepChangeEmail,
        ContractBlockedCase.otherPartyPending =>
          input.isClient
              ? l10n.contractStepDriverFixes
              : l10n.contractStepClientFixes,
        ContractBlockedCase.sendFailedTechnical => l10n.contractStepSending,
        ContractBlockedCase.documentFailed => l10n.contractStepNotGenerated,
        ContractBlockedCase.signingUnavailable => l10n.contractStepReleased,
      },
      state: blockedCase == ContractBlockedCase.documentFailed
          ? VanepTimelineState.failed
          : VanepTimelineState.current,
    ),
    for (final party in ContractViewer.values)
      if (signedAtOf(contract, party) == null)
        VanepTimelineEntry(
          label: signsStepLabelOf(l10n, party: party, viewer: input.viewer),
        ),
  ];
}
