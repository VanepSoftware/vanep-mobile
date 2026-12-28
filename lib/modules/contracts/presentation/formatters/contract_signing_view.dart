import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_document_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

// Where a contract that waits for signatures is, for the person looking.
enum ContractSigningStep {
  generatingDocument,
  documentSlow,
  documentProblem,
  documentReady,
  preparing,
  preparingSlow,
  yourTurn,
  waitingOther,
  confirming,
  confirmMissing,
  finishing,
  finishingSlow,
  deadlinePassed,
}

ContractSigningStep contractSigningStepOf(ContractPageInput input) {
  final contract = input.contract;
  final signature = contract.signature;
  final phase = input.signingPhase;
  final document = contractDocumentViewOf(
    contract.document,
    isSlow: input.isDocumentSlow,
  );
  return switch (document) {
    ContractDocumentView.generating => ContractSigningStep.generatingDocument,
    ContractDocumentView.none ||
    ContractDocumentView.slow => ContractSigningStep.documentSlow,
    ContractDocumentView.unavailable => ContractSigningStep.documentProblem,
    ContractDocumentView.ready when signature == null =>
      ContractSigningStep.documentReady,
    ContractDocumentView.ready => switch (signature!.status) {
      SignatureStatus.finishing || SignatureStatus.signed =>
        phase == ContractSigningPhase.finishingSlow
            ? ContractSigningStep.finishingSlow
            : ContractSigningStep.finishing,
      _ when phase == ContractSigningPhase.confirming =>
        ContractSigningStep.confirming,
      _ when phase == ContractSigningPhase.confirmMissing =>
        ContractSigningStep.confirmMissing,
      SignatureStatus.awaitingClient || SignatureStatus.awaitingDriver
          when hasTurnDeadlinePassed(signature, input.now) =>
        ContractSigningStep.deadlinePassed,
      SignatureStatus.awaitingClient || SignatureStatus.awaitingDriver =>
        isViewerTurn(signature, input.viewer)
            ? ContractSigningStep.yourTurn
            : ContractSigningStep.waitingOther,
      _ =>
        phase == ContractSigningPhase.preparingSlow
            ? ContractSigningStep.preparingSlow
            : ContractSigningStep.preparing,
    },
  };
}

ContractPageView signingPageViewOf(ContractPageInput input) {
  final step = contractSigningStepOf(input);
  final showsRefusal = showsRefusalOf(input, step);
  return ContractPageView(
    showsChat: true,
    hero: signingHeroOf(input, step),
    timeline: signingTimelineOf(input, step),
    hasTimelineTitle: true,
    timelineNote: step == ContractSigningStep.confirming
        ? ContractNoteView(
            input.l10n.contractReopenSigningNote,
            icon: Icons.help_outline,
          )
        : null,
    price: signingPriceOf(input),
    rows: signingRowsOf(input, step),
    endNote:
        showsRefusal &&
            !input.isClient &&
            step == ContractSigningStep.waitingOther
        ? ContractNoteView(input.l10n.contractRefuseEarlyNote)
        : null,
    closing: showsRefusal ? ContractAction.refuse : null,
    footer: signingFooterOf(input, step),
  );
}

ContractHeroView signingHeroOf(
  ContractPageInput input,
  ContractSigningStep step,
) {
  final l10n = input.l10n;
  final deadline = openDeadlineOf(input);
  final deadlineView = deadline == null
      ? null
      : contractDeadlineViewOf(l10n, now: input.now, deadline: deadline);
  final (illustration, title, text) = switch (step) {
    ContractSigningStep.generatingDocument => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractPreparingDocumentTitle,
      l10n.contractTakesSeconds,
    ),
    ContractSigningStep.documentSlow => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractPreparingDocumentTitle,
      l10n.contractTakesLonger,
    ),
    ContractSigningStep.documentProblem => (
      VanepIllustrationAsset.contractProblem,
      l10n.contractDocumentProblemTitle,
      l10n.contractDocumentProblemMessage,
    ),
    ContractSigningStep.documentReady when input.isClient => (
      VanepIllustrationAsset.contractSigning,
      l10n.contractYourTurnTitle,
      l10n.contractYourTurnThenDriver,
    ),
    ContractSigningStep.documentReady => (
      VanepIllustrationAsset.proposalUnanswered,
      l10n.contractWaitingClientTitle,
      l10n.contractWaitingClientReady,
    ),
    ContractSigningStep.preparing => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractPreparingTitle,
      l10n.contractTakesSeconds,
    ),
    ContractSigningStep.preparingSlow => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractPreparingTitle,
      l10n.contractTakesLonger,
    ),
    ContractSigningStep.yourTurn => (
      VanepIllustrationAsset.contractSigning,
      l10n.contractYourTurnTitle,
      null,
    ),
    ContractSigningStep.waitingOther when input.isClient => (
      VanepIllustrationAsset.contractWaiting,
      l10n.contractWaitingDriverTitle(firstNameOf(input.contract.driverName)),
      deadline == null
          ? l10n.contractYouAlreadySigned
          : l10n.contractWaitingDriverUntil(
              formatWeekdayAndTime(l10n, deadline),
            ),
    ),
    ContractSigningStep.waitingOther => (
      VanepIllustrationAsset.proposalUnanswered,
      l10n.contractWaitingClientTitle,
      deadline == null
          ? l10n.contractWaitingClientReady
          : l10n.contractWaitingClientUntil(
              formatWeekdayAndTime(l10n, deadline),
            ),
    ),
    ContractSigningStep.confirming => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractConfirmingTitle,
      l10n.contractTakesSeconds,
    ),
    ContractSigningStep.confirmMissing => (
      VanepIllustrationAsset.contractProblem,
      l10n.contractConfirmMissingTitle,
      l10n.contractConfirmMissingMessage,
    ),
    ContractSigningStep.finishing => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractBothSignedTitle,
      l10n.contractFinishingMessage,
    ),
    ContractSigningStep.finishingSlow => (
      VanepIllustrationAsset.contractPreparing,
      l10n.contractBothSignedTitle,
      l10n.contractTakesLonger,
    ),
    ContractSigningStep.deadlinePassed => (
      VanepIllustrationAsset.proposalExpired,
      l10n.contractDeadlinePassedTitle,
      l10n.contractDeadlinePassedMessage,
    ),
  };
  final showsDeadline =
      step == ContractSigningStep.yourTurn ||
      step == ContractSigningStep.confirmMissing;
  return ContractHeroView(
    illustration: illustration,
    title: title,
    text: text,
    deadline: showsDeadline ? deadlineView : null,
    isInCard: true,
  );
}

List<VanepTimelineEntry> signingTimelineOf(
  ContractPageInput input,
  ContractSigningStep step,
) {
  final l10n = input.l10n;
  final contract = input.contract;
  final documentStep = switch (step) {
    ContractSigningStep.generatingDocument ||
    ContractSigningStep.documentSlow => VanepTimelineEntry(
      label: l10n.contractStepAlmostReady,
      state: VanepTimelineState.current,
      isBusy: true,
    ),
    ContractSigningStep.documentProblem => VanepTimelineEntry(
      label: l10n.contractStepProblem,
      state: VanepTimelineState.current,
    ),
    _ => null,
  };
  final isFinishing =
      step == ContractSigningStep.finishing ||
      step == ContractSigningStep.finishingSlow;
  return [
    acceptedStepOf(l10n, contract),
    ?documentStep,
    for (final party in ContractViewer.values)
      partyStepOf(input, step, party, hasDocument: documentStep == null),
    if (isFinishing)
      VanepTimelineEntry(
        label: l10n.contractStepAlmostReady,
        state: VanepTimelineState.current,
        isBusy: true,
      ),
    if (documentStep == null && step != ContractSigningStep.deadlinePassed)
      VanepTimelineEntry(
        label: l10n.contractFirstTrip,
        date: formatDayAndShortMonth(l10n, firstTripDayOf(contract)),
      ),
  ];
}

VanepTimelineEntry partyStepOf(
  ContractPageInput input,
  ContractSigningStep step,
  ContractViewer party, {
  required bool hasDocument,
}) {
  final l10n = input.l10n;
  final contract = input.contract;
  final signature = contract.signature;
  final signedAt = signedAtOf(contract, party);
  if (signedAt != null) {
    return signedStepOf(
      l10n,
      party: party,
      viewer: input.viewer,
      signedAt: signedAt,
    );
  }
  final label = signsStepLabelOf(l10n, party: party, viewer: input.viewer);
  // Before it is sent, the client is the first to sign.
  final turn = signature == null
      ? ContractViewer.client
      : signatureTurnOf(signature) ?? ContractViewer.client;
  if (!hasDocument || turn != party) return VanepTimelineEntry(label: label);
  if (step == ContractSigningStep.deadlinePassed) {
    final deadline = signature?.deadlineAt;
    return VanepTimelineEntry(
      label: party == input.viewer
          ? l10n.contractStepYouDidNotSign
          : party == ContractViewer.driver
          ? l10n.contractStepDriverDidNotSign
          : l10n.contractStepClientDidNotSign,
      date: deadline == null ? null : formatDayAndMonth(l10n, deadline),
      state: VanepTimelineState.failed,
    );
  }
  final deadline = openDeadlineOf(input);
  final isBusy =
      step == ContractSigningStep.confirming ||
      step == ContractSigningStep.preparing ||
      step == ContractSigningStep.preparingSlow;
  return VanepTimelineEntry(
    label: label,
    state: VanepTimelineState.current,
    isBusy: isBusy,
    date: deadline == null || isBusy
        ? null
        : l10n.contractUntil(
            isDeadlineUrgent(input.now, deadline)
                ? formatTimeOfInstant(l10n, deadline)
                : formatDayAndMonth(l10n, deadline),
          ),
  );
}

// Once it passes, the page stops saying until when one can sign: a signature
// that did not arrive keeps its page past the deadline.
DateTime? openDeadlineOf(ContractPageInput input) {
  final signature = input.contract.signature;
  if (signature == null || hasTurnDeadlinePassed(signature, input.now)) {
    return null;
  }
  return signature.deadlineAt;
}

ContractPriceView signingPriceOf(ContractPageInput input) {
  final l10n = input.l10n;
  final contract = input.contract;
  final fee = input.summary?.enrollmentFeeCents;
  return ContractPriceView(
    total: formatMoney(l10n, contract.totalAmountCents),
    installments: l10n.contractInstallmentsOf(
      contract.installments,
      formatMoney(l10n, contract.installmentAmountCents),
    ),
    period: contractPeriodOf(l10n, contract),
    enrollmentFee: fee == null ? null : formatMoney(l10n, fee),
  );
}

// Once the person signed, what is left to check is who goes and the PDF.
List<ContractRowView> signingRowsOf(
  ContractPageInput input,
  ContractSigningStep step,
) {
  final l10n = input.l10n;
  final contract = input.contract;
  final signature = contract.signature;
  final hasSigned =
      signature != null && hasViewerSigned(signature, input.viewer);
  final vehicle = contract.vehicle;
  return [
    if (!hasSigned)
      ContractPartyRow(
        name: input.isClient ? contract.driverName : contract.clientName,
        role: input.isClient
            ? l10n.contractPartyDriver
            : l10n.contractPartyClient,
        opensProfile: input.isClient,
      ),
    ...studentRowsOf(input),
    if (!input.isClient && vehicle != null)
      ContractVanRow(model: vehicle.model, plate: vehicle.plate),
    if (!hasSigned && input.summary != null) const ContractClausesRow(),
    ?signingPdfRowOf(l10n, contract, step),
  ];
}

ContractPdfRow? signingPdfRowOf(
  AppLocalizations l10n,
  Contract contract,
  ContractSigningStep step,
) {
  if (contract.document == null) return null;
  return switch (step) {
    ContractSigningStep.generatingDocument ||
    ContractSigningStep.documentSlow => ContractPdfRow(
      label: l10n.contractPdfRow,
      hint: l10n.contractPdfGenerating,
      isAvailable: false,
    ),
    ContractSigningStep.documentProblem => ContractPdfRow(
      label: l10n.contractPdfRow,
      hint: l10n.contractPdfUnavailable,
      isAvailable: false,
    ),
    ContractSigningStep.finishing ||
    ContractSigningStep.finishingSlow => ContractPdfRow(
      label: l10n.contractPdfRow,
      hint: l10n.contractPdfUnsignedHint,
    ),
    _ => pdfRowOf(l10n, contract),
  };
}

ContractFooterView? signingFooterOf(
  ContractPageInput input,
  ContractSigningStep step,
) {
  final isClient = input.isClient;
  final review = ContractFooterView(
    primary: ContractAction.review,
    isPrimaryEnabled: input.summary != null,
  );
  const waitingReview = ContractFooterView(
    primary: ContractAction.review,
    isPrimaryEnabled: false,
  );
  return switch (step) {
    ContractSigningStep.generatingDocument ||
    ContractSigningStep.preparing => isClient ? waitingReview : null,
    ContractSigningStep.documentSlow || ContractSigningStep.preparingSlow =>
      const ContractFooterView(primary: ContractAction.refresh),
    ContractSigningStep.documentProblem => const ContractFooterView(
      primary: ContractAction.refresh,
      secondary: ContractAction.talkToSupport,
    ),
    ContractSigningStep.documentReady => isClient ? review : null,
    ContractSigningStep.yourTurn => review,
    ContractSigningStep.confirming => const ContractFooterView(
      secondary: ContractAction.reopenSigning,
    ),
    ContractSigningStep.confirmMissing => const ContractFooterView(
      primary: ContractAction.reopenSigning,
      secondary: ContractAction.refresh,
    ),
    ContractSigningStep.waitingOther ||
    ContractSigningStep.finishing ||
    ContractSigningStep.finishingSlow ||
    ContractSigningStep.deadlinePassed => null,
  };
}

// Whoever just opened the signing page is not offered to refuse on impulse,
// until the app says that the signature did not arrive.
bool showsRefusalOf(ContractPageInput input, ContractSigningStep step) {
  final signature = input.contract.signature;
  if (signature == null) return false;
  final isOfferedHere = switch (step) {
    ContractSigningStep.yourTurn ||
    ContractSigningStep.preparing ||
    ContractSigningStep.preparingSlow ||
    ContractSigningStep.waitingOther => !input.hasTriedSigning,
    ContractSigningStep.confirmMissing => !hasTurnDeadlinePassed(
      signature,
      input.now,
    ),
    _ => false,
  };
  return isOfferedHere && canViewerRefuse(signature, input.viewer);
}

// "47 h" while it is the client's turn to sign, for "Proposta aceita".
String? clientSignatureHoursLeftOf(
  AppLocalizations l10n,
  Contract? contract,
  DateTime now,
) {
  final signature = contract?.signature;
  final deadline = signature?.deadlineAt;
  if (signature == null ||
      deadline == null ||
      signatureTurnOf(signature) != ContractViewer.client) {
    return null;
  }
  return formatHoursLeft(l10n, now, deadline);
}
