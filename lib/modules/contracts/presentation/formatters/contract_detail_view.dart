import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_student_rows.dart';

class ContractDetailRow extends Equatable {
  const ContractDetailRow({required this.label, required this.values});

  final String label;

  final List<String> values;

  @override
  List<Object?> get props => [label, values];
}

// Amount, students and period in one card, where the whole contract is a
// link away (the cancelled and the signed pages).
List<ContractDetailRow> contractOverviewRowsOf(
  AppLocalizations l10n,
  Contract contract,
) {
  return [
    ContractDetailRow(
      label: l10n.contractRowAmount,
      values: [
        formatInstallments(
          l10n,
          contract.installments,
          contract.installmentAmountCents,
        ),
      ],
    ),
    ContractDetailRow(
      label: contract.items.length == 1
          ? l10n.contractRowStudent
          : l10n.contractRowStudents,
      values: [
        for (final item in contract.items)
          l10n.contractStudentLine(item.dependentName, item.schoolName),
      ],
    ),
    ContractDetailRow(
      label: l10n.contractRowPeriod,
      values: [formatCalendarRange(l10n, contract.startsOn, contract.endsOn)],
    ),
  ];
}

class ContractParty extends Equatable {
  const ContractParty({required this.name, required this.role});

  final String name;

  final String role;

  @override
  List<Object?> get props => [name, role];
}

enum ContractStatusTone { positive, attention, neutral, negative }

// What the footer of a contract in its term offers.
enum ContractTermAction {
  followTodayRoute,
  seeTodayRoute,
  requestQuote,
  talkToDriver,
}

ContractStatusTone contractStatusToneOf(ContractStatus? status) {
  return switch (status) {
    ContractStatus.active ||
    ContractStatus.signed => ContractStatusTone.positive,
    ContractStatus.awaitingSignatures ||
    ContractStatus.suspended => ContractStatusTone.attention,
    ContractStatus.terminated ||
    ContractStatus.cancelled => ContractStatusTone.negative,
    ContractStatus.ended ||
    ContractStatus.superseded ||
    null => ContractStatusTone.neutral,
  };
}

class ContractDetailView extends Equatable {
  const ContractDetailView({
    required this.statusLine,
    required this.totalAmount,
    required this.installmentsLine,
    required this.summaryRows,
    required this.parties,
    required this.showsSignActions,
    required this.hasClauses,
    required this.hasDocument,
    required this.pdfLabel,
    this.statusHint,
    this.statusTone = ContractStatusTone.neutral,
    this.showsWaitingIcon = false,
    this.showsSignatureIcon = false,
    this.students = const [],
    this.documentView = ContractDocumentView.none,
    this.showsStatusLine = true,
    this.opensPdf = true,
    this.pdfStateHint,
    this.documentNotice,
    this.documentFooter,
    this.pdfHint,
    this.signatureView = ContractSignatureView.none,
    this.signatureCard,
    this.signatureLines = const [],
    this.signatureFooter = const ContractSignatureFooterView(),
    this.signatureNote,
    this.showsRefusal = false,
    this.showsAmendmentNote = true,
    this.signedPdfVersion,
    this.phase,
    this.endedNotice,
    this.termActions = const [],
  });

  final String statusLine;

  final String? statusHint;

  final ContractStatusTone statusTone;

  final String totalAmount;

  final String installmentsLine;

  final List<ContractDetailRow> summaryRows;

  final List<ContractParty> parties;

  final bool showsSignActions;

  final bool hasClauses;
  final bool hasDocument;

  final bool showsWaitingIcon;

  final bool showsSignatureIcon;

  final List<ContractStudentRow> students;

  final ContractDocumentView documentView;

  // "Aguardando … assinar" only once the PDF exists (D17).
  final bool showsStatusLine;

  final bool opensPdf;

  final String? pdfStateHint;

  final ContractDocumentNoticeView? documentNotice;

  final ContractDocumentFooterView? documentFooter;
  final String pdfLabel;

  final String? pdfHint;

  final ContractSignatureView signatureView;

  final ContractSignatureCardView? signatureCard;

  // In place of "Partes" when the contract has a signature (R06a).
  final List<ContractSignatureLineView> signatureLines;

  final ContractSignatureFooterView signatureFooter;

  final ContractSignatureNoteView? signatureNote;

  final bool showsRefusal;

  final bool showsAmendmentNote;

  // The PDF row opens the signed file of this version instead of the
  // original (D10).
  final String? signedPdfVersion;

  final ContractPhase? phase;

  // Where the students went once the contract ended.
  final String? endedNotice;

  final List<ContractTermAction> termActions;

  @override
  List<Object?> get props => [
    statusLine,
    statusHint,
    statusTone,
    totalAmount,
    installmentsLine,
    summaryRows,
    parties,
    showsSignActions,
    hasClauses,
    hasDocument,
    showsWaitingIcon,
    showsSignatureIcon,
    students,
    documentView,
    showsStatusLine,
    opensPdf,
    pdfStateHint,
    documentNotice,
    documentFooter,
    pdfLabel,
    pdfHint,
    signatureView,
    signatureCard,
    signatureLines,
    signatureFooter,
    signatureNote,
    showsRefusal,
    showsAmendmentNote,
    signedPdfVersion,
    phase,
    endedNotice,
    termActions,
  ];
}

// Where the back is with the contract PDF, as the detail shows it.
enum ContractDocumentView {
  none,
  ready,
  generating,
  slow,
  unavailable;

  bool get isInProgress =>
      this == generating || this == slow || this == unavailable;
}

class ContractDocumentNoticeView extends Equatable {
  const ContractDocumentNoticeView({
    required this.title,
    this.message,
    this.offersRefresh = false,
  });

  final String title;

  final String? message;

  final bool offersRefresh;

  @override
  List<Object?> get props => [title, message, offersRefresh];
}

class ContractDocumentFooterView extends Equatable {
  const ContractDocumentFooterView({
    required this.label,
    this.isWorking = false,
  });

  final String label;

  final bool isWorking;

  @override
  List<Object?> get props => [label, isWorking];
}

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

ContractDocumentNoticeView? clientDocumentNoticeOf(
  AppLocalizations l10n,
  ContractDocumentView document,
) {
  return switch (document) {
    ContractDocumentView.generating => ContractDocumentNoticeView(
      title: l10n.contractDocumentGeneratingTitle,
      message: l10n.contractDocumentGeneratingMessage,
    ),
    ContractDocumentView.slow => ContractDocumentNoticeView(
      title: l10n.contractDocumentSlowTitle,
      message: l10n.contractDocumentSlowMessage,
      offersRefresh: true,
    ),
    ContractDocumentView.unavailable => ContractDocumentNoticeView(
      title: l10n.contractDocumentUnavailableTitle,
      message: l10n.contractDocumentUnavailableMessage,
    ),
    ContractDocumentView.none || ContractDocumentView.ready => null,
  };
}

ContractDocumentNoticeView? driverDocumentNoticeOf(
  AppLocalizations l10n,
  ContractDocumentView document,
) {
  return switch (document) {
    ContractDocumentView.generating ||
    ContractDocumentView.slow => ContractDocumentNoticeView(
      title: l10n.contractDocumentDriverGeneratingTitle,
      message: l10n.contractDocumentDriverGeneratingMessage,
      offersRefresh: document == ContractDocumentView.slow,
    ),
    ContractDocumentView.unavailable => ContractDocumentNoticeView(
      title: l10n.contractDocumentUnavailableTitle,
      message: l10n.contractDocumentDriverUnavailableMessage,
    ),
    ContractDocumentView.none || ContractDocumentView.ready => null,
  };
}

ContractDocumentFooterView? clientDocumentFooterOf(
  AppLocalizations l10n,
  ContractDocumentView document,
) {
  return switch (document) {
    ContractDocumentView.generating ||
    ContractDocumentView.slow => ContractDocumentFooterView(
      label: l10n.contractDocumentGeneratingButton,
      isWorking: true,
    ),
    ContractDocumentView.unavailable => ContractDocumentFooterView(
      label: l10n.contractDocumentUnavailableButton,
    ),
    ContractDocumentView.none || ContractDocumentView.ready => null,
  };
}

String? pdfStateHintOf(AppLocalizations l10n, ContractDocumentView document) {
  return switch (document) {
    ContractDocumentView.generating ||
    ContractDocumentView.slow => l10n.contractPdfGenerating,
    ContractDocumentView.unavailable => l10n.contractPdfUnavailable,
    ContractDocumentView.none || ContractDocumentView.ready => null,
  };
}

ContractDetailView buildContractDetailView(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractSummary? summary,
  required ContractViewer viewer,
  required DateTime now,
  bool isDocumentSlow = false,
  ContractSigningPhase signingPhase = ContractSigningPhase.none,
  bool hasTriedSigning = false,
}) {
  final isAwaiting = contract.status == ContractStatus.awaitingSignatures;
  final isClient = viewer == ContractViewer.client;
  final document = contractDocumentViewOf(
    contract.document,
    isSlow: isDocumentSlow,
  );
  final isDocumentInProgress = document.isInProgress;
  final signatureView = contractSignatureViewOf(
    contract: contract,
    viewer: viewer,
    phase: signingPhase,
    now: now,
  );
  final hasSignatureView = signatureView != ContractSignatureView.none;
  final signatureFooter = contractSignatureFooterOf(
    view: signatureView,
    viewer: viewer,
  );
  final showsRefusal = showsSignatureRefusal(
    view: signatureView,
    contract: contract,
    viewer: viewer,
    hasTriedSigning: hasTriedSigning,
  );
  // The signed PDF stays once the contract is in force (D10).
  final signedPdfVersion = contract.signature?.status == SignatureStatus.signed
      ? contract.signature?.signedPdfSha256
      : null;
  final originalPdfLabel = isClient
      ? l10n.contractPdfRow
      : l10n.contractFullPdfRow;
  final phase = contractPhaseOf(
    status: contract.status,
    startsOn: contract.startsOn,
    today: now,
  );
  return ContractDetailView(
    statusLine: switch (phase) {
      _ when isRunning(phase, contract.status) => l10n.contractStatusActive,
      ContractPhase.ended => l10n.contractEndedTitle,
      _ => contractStatusLineOf(l10n, contract, viewer),
    },
    statusTone: contractStatusToneOf(contract.status),
    statusHint: contractStatusHintOf(
      l10n,
      contract: contract,
      viewer: viewer,
      phase: phase,
    ),
    totalAmount: formatMoney(l10n, contract.totalAmountCents),
    installmentsLine: l10n.contractInstallmentsLine(
      formatInstallments(
        l10n,
        contract.installments,
        contract.installmentAmountCents,
      ),
      contract.dueDay,
    ),
    summaryRows: isClient
        ? contractSummaryRows(l10n, contract, summary)
        : driverContractSummaryRows(l10n, contract, summary),
    parties: [
      ContractParty(name: contract.clientName, role: l10n.contractPartyClient),
      ContractParty(
        name: contract.driverName,
        role: isClient ? l10n.contractPartyDriver : l10n.contractPartyDriverYou,
      ),
    ],
    showsSignActions: hasSignatureView
        ? signatureFooter.primary == ContractSignatureAction.review
        : contract.signature == null &&
              isClient &&
              isAwaiting &&
              document == ContractDocumentView.ready,
    hasClauses: summary != null,
    hasDocument: contract.document != null,
    showsWaitingIcon: !isClient && isAwaiting,
    showsSignatureIcon: isClient && isAwaiting,
    students: contractStudentRows(l10n, contract, viewer),
    documentView: document,
    showsStatusLine: !isDocumentInProgress,
    opensPdf: !isDocumentInProgress,
    pdfStateHint: pdfStateHintOf(l10n, document),
    documentNotice: isClient
        ? clientDocumentNoticeOf(l10n, document)
        : driverDocumentNoticeOf(l10n, document),
    documentFooter: isClient && isAwaiting
        ? clientDocumentFooterOf(l10n, document)
        : null,
    pdfLabel: signedPdfVersion != null
        ? l10n.contractSignedPdfRow
        : originalPdfLabel,
    pdfHint: switch (signatureView) {
      _ when signedPdfVersion != null => null,
      ContractSignatureView.finishing ||
      ContractSignatureView.finishingSlow => l10n.contractPdfUnsignedHint,
      _ => null,
    },
    signatureView: signatureView,
    signatureCard: contractSignatureCardOf(
      l10n,
      view: signatureView,
      contract: contract,
      viewer: viewer,
      now: now,
    ),
    signatureLines: contractSignatureLinesOf(
      l10n,
      view: signatureView,
      contract: contract,
      viewer: viewer,
      now: now,
    ),
    signatureFooter: signatureFooter,
    signatureNote: contractSignatureNoteOf(
      l10n,
      view: signatureView,
      contract: contract,
      viewer: viewer,
      showsRefusal: showsRefusal,
    ),
    showsRefusal: showsRefusal,
    showsAmendmentNote:
        phase != ContractPhase.ended && showsAmendmentNoteOf(signatureView),
    signedPdfVersion: signedPdfVersion,
    phase: phase,
    endedNotice: phase == ContractPhase.ended
        ? contractEndedNoticeOf(l10n, contract: contract, viewer: viewer)
        : null,
    termActions: contractTermActionsOf(
      status: contract.status,
      phase: phase,
      viewer: viewer,
    ),
  );
}

// In force and not suspended: the van runs today.
bool isRunning(ContractPhase? phase, ContractStatus? status) =>
    (phase == ContractPhase.startsToday || phase == ContractPhase.inForce) &&
    status != ContractStatus.suspended;

String? contractStatusHintOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractViewer viewer,
  required ContractPhase? phase,
}) {
  final isClient = viewer == ContractViewer.client;
  if (contract.status == ContractStatus.awaitingSignatures) {
    return isClient ? l10n.contractStatusAwaitingYourSignatureHint : null;
  }
  return switch (phase) {
    ContractPhase.startsToday when isClient => l10n.contractStartedToday(
      contractStudentsOf(l10n, contract),
    ),
    ContractPhase.ended => l10n.contractEndedOn(
      formatLongCalendarDate(l10n, contract.endsOn),
    ),
    _ => null,
  };
}

String contractEndedNoticeOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractViewer viewer,
}) {
  final students = contractStudentsOf(l10n, contract);
  final count = contract.items.length;
  return switch (viewer) {
    ContractViewer.client => l10n.contractEndedClientNotice(
      count,
      students,
      contract.driverDisplayName,
    ),
    ContractViewer.driver => l10n.contractEndedDriverNotice(count, students),
  };
}

// The signed contract before its start has a page of its own, with its own
// footer; this one is for the contract in force or ended.
List<ContractTermAction> contractTermActionsOf({
  required ContractStatus? status,
  required ContractPhase? phase,
  required ContractViewer viewer,
}) {
  final isClient = viewer == ContractViewer.client;
  final runsToday = isRunning(phase, status);
  return switch (phase) {
    ContractPhase.startsToday || ContractPhase.inForce => [
      if (runsToday)
        isClient
            ? ContractTermAction.followTodayRoute
            : ContractTermAction.seeTodayRoute,
      if (isClient) ContractTermAction.talkToDriver,
    ],
    ContractPhase.ended when isClient => const [
      ContractTermAction.requestQuote,
      ContractTermAction.talkToDriver,
    ],
    _ => const [],
  };
}

String contractStatusLineOf(
  AppLocalizations l10n,
  Contract contract,
  ContractViewer viewer,
) {
  final status = contract.status;
  if (status != ContractStatus.awaitingSignatures) {
    return contractStatusLabel(l10n, status);
  }
  return switch (viewer) {
    ContractViewer.client => l10n.contractStatusAwaitingYourSignature,
    ContractViewer.driver => l10n.contractStatusAwaitingClientSignature(
      firstNameOf(contract.clientName),
    ),
  };
}

String contractStatusLabel(AppLocalizations l10n, ContractStatus? status) {
  return switch (status) {
    null => l10n.contractStatusUnknown,
    ContractStatus.awaitingSignatures => l10n.contractStatusAwaitingSignatures,
    ContractStatus.signed => l10n.contractStatusSigned,
    ContractStatus.active => l10n.contractStatusActive,
    ContractStatus.suspended => l10n.contractStatusSuspended,
    ContractStatus.ended => l10n.contractStatusEnded,
    ContractStatus.terminated => l10n.contractStatusTerminated,
    ContractStatus.cancelled => l10n.contractStatusCancelled,
    ContractStatus.superseded => l10n.contractStatusSuperseded,
  };
}

List<ContractDetailRow> contractSummaryRows(
  AppLocalizations l10n,
  Contract contract,
  ContractSummary? summary,
) {
  final vehicle = summary?.vehicle;
  final fee = summary?.enrollmentFeeCents;
  return [
    ContractDetailRow(
      label: l10n.contractRowDriver,
      values: [contract.driverName],
    ),
    if (vehicle != null)
      ContractDetailRow(
        label: l10n.contractRowVan,
        values: [l10n.contractVanLine(vehicle.model, vehicle.plate)],
      ),
    ContractDetailRow(
      label: l10n.contractRowPeriod,
      values: [formatCalendarRange(l10n, contract.startsOn, contract.endsOn)],
    ),
    if (fee != null)
      ContractDetailRow(
        label: l10n.contractRowEnrollmentFee,
        values: [formatMoney(l10n, fee)],
      ),
  ];
}

// The driver reads the students in their own section, so the summary keeps
// only the terms that are not about each child.
List<ContractDetailRow> driverContractSummaryRows(
  AppLocalizations l10n,
  Contract contract,
  ContractSummary? summary,
) {
  final vehicle = summary?.vehicle;
  final fee = summary?.enrollmentFeeCents;
  return [
    if (vehicle != null)
      ContractDetailRow(
        label: l10n.contractRowVan,
        values: [l10n.contractVanLine(vehicle.model, vehicle.plate)],
      ),
    ContractDetailRow(
      label: l10n.contractRowPeriod,
      values: [formatCalendarRange(l10n, contract.startsOn, contract.endsOn)],
    ),
    if (fee != null)
      ContractDetailRow(
        label: l10n.contractRowEnrollmentFee,
        values: [formatMoney(l10n, fee)],
      ),
  ];
}
