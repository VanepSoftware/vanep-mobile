import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/postal_address_display.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

class ContractDetailRow extends Equatable {
  const ContractDetailRow({required this.label, required this.values});

  final String label;

  final List<String> values;

  @override
  List<Object?> get props => [label, values];
}

class ContractParty extends Equatable {
  const ContractParty({required this.name, required this.role});

  final String name;

  final String role;

  @override
  List<Object?> get props => [name, role];
}

// One weekday of a student's routine; a null time means no trip that leg.
class ContractScheduleDay extends Equatable {
  const ContractScheduleDay({required this.day, this.outbound, this.homebound});

  final String day;

  final String? outbound;

  final String? homebound;

  @override
  List<Object?> get props => [day, outbound, homebound];
}

class ContractStudentLine extends Equatable {
  const ContractStudentLine({required this.title, required this.scheduleDays});

  final String title;

  final List<ContractScheduleDay> scheduleDays;

  @override
  List<Object?> get props => [title, scheduleDays];
}

class ContractStudentCard extends Equatable {
  const ContractStudentCard({
    required this.name,
    required this.subtitle,
    required this.rows,
    required this.scheduleDays,
  });

  final String name;

  final String subtitle;

  final List<ContractDetailRow> rows;

  final List<ContractScheduleDay> scheduleDays;

  @override
  List<Object?> get props => [name, subtitle, rows, scheduleDays];
}

class ContractDetailView extends Equatable {
  const ContractDetailView({
    required this.statusLine,
    required this.totalAmount,
    required this.installmentsLine,
    required this.summaryRows,
    required this.boardingRows,
    required this.parties,
    required this.showsSignActions,
    required this.hasClauses,
    required this.hasDocument,
    required this.pdfLabel,
    this.statusHint,
    this.showsWaitingIcon = false,
    this.showsSignatureIcon = false,
    this.studentLines = const [],
    this.studentCards = const [],
    this.documentView = ContractDocumentView.none,
    this.showsStatusLine = true,
    this.opensPdf = true,
    this.pdfStateHint,
    this.documentNotice,
    this.documentFooter,
    this.boardingNote,
    this.clausesHint,
    this.pdfHint,
    this.signatureView = ContractSignatureView.none,
    this.signatureCard,
    this.signatureLines = const [],
    this.signatureFooter = const ContractSignatureFooterView(),
    this.signatureNote,
    this.showsRefusal = false,
    this.showsAmendmentNote = true,
    this.signedPdfVersion,
  });

  final String statusLine;

  final String? statusHint;

  final String totalAmount;

  final String installmentsLine;

  final List<ContractDetailRow> summaryRows;

  final List<ContractDetailRow> boardingRows;

  final List<ContractParty> parties;

  final bool showsSignActions;

  final bool hasClauses;
  final bool hasDocument;

  final bool showsWaitingIcon;

  final bool showsSignatureIcon;

  final List<ContractStudentLine> studentLines;

  final List<ContractStudentCard> studentCards;

  final ContractDocumentView documentView;

  // "Aguardando … assinar" only once the PDF exists (D17).
  final bool showsStatusLine;

  final bool opensPdf;

  final String? pdfStateHint;

  final ContractDocumentNoticeView? documentNotice;

  final ContractDocumentFooterView? documentFooter;
  final String? boardingNote;

  final String? clausesHint;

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

  @override
  List<Object?> get props => [
    statusLine,
    statusHint,
    totalAmount,
    installmentsLine,
    summaryRows,
    boardingRows,
    parties,
    showsSignActions,
    hasClauses,
    hasDocument,
    showsWaitingIcon,
    showsSignatureIcon,
    studentLines,
    studentCards,
    documentView,
    showsStatusLine,
    opensPdf,
    pdfStateHint,
    documentNotice,
    documentFooter,
    boardingNote,
    clausesHint,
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
  final originalPdfHint = isClient ? null : l10n.contractFullPdfRowHint;
  return ContractDetailView(
    statusLine: contractStatusLineOf(l10n, contract, viewer),
    statusHint: isClient && isAwaiting
        ? l10n.contractStatusAwaitingYourSignatureHint
        : null,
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
    boardingRows: isClient ? const [] : contractBoardingRows(l10n, contract),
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
    studentLines: isClient ? const [] : driverStudentLines(l10n, contract),
    studentCards: isClient ? clientStudentCards(l10n, contract) : const [],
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
    boardingNote: isClient ? null : l10n.contractBoardingFullAddressNote,
    clausesHint: isClient ? null : l10n.contractClausesRowHint,
    pdfLabel: signedPdfVersion != null
        ? l10n.contractSignedPdfRow
        : originalPdfLabel,
    pdfHint: switch (signatureView) {
      _ when signedPdfVersion != null => l10n.contractSignedPdfRowHint,
      ContractSignatureView.finishing ||
      ContractSignatureView.finishingSlow => l10n.contractPdfUnsignedHint,
      _ => originalPdfHint,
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
    showsAmendmentNote: showsAmendmentNoteOf(signatureView),
    signedPdfVersion: signedPdfVersion,
  );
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

List<ContractStudentLine> driverStudentLines(
  AppLocalizations l10n,
  Contract contract,
) {
  return [
    for (final item in contract.items)
      ContractStudentLine(
        title: l10n.contractStudentLine(item.dependentName, item.schoolName),
        scheduleDays: contractScheduleDays(l10n, item.slots),
      ),
  ];
}

List<ContractStudentCard> clientStudentCards(
  AppLocalizations l10n,
  Contract contract,
) {
  return [
    for (final item in contract.items)
      ContractStudentCard(
        name: item.dependentName,
        subtitle: contractSchoolAndShift(l10n, item),
        rows: [
          ContractDetailRow(
            label: l10n.contractBoardingTitle,
            values: [contractStreetLine(item)],
          ),
        ],
        scheduleDays: contractScheduleDays(l10n, item.slots),
      ),
  ];
}

// "Colégio Delta · tarde" when every slot shares one shift, else the school.
String contractSchoolAndShift(AppLocalizations l10n, ContractItem item) {
  final shifts = {for (final slot in item.slots) slot.shift};
  if (shifts.length != 1) return item.schoolName;
  return l10n.contractStudentLine(
    item.schoolName,
    operationShiftLabel(l10n, shifts.single).toLowerCase(),
  );
}

List<ContractDetailRow> contractBoardingRows(
  AppLocalizations l10n,
  Contract contract,
) {
  final items = contract.items;
  final isSingle = items.length == 1;
  return [
    ContractDetailRow(
      label: l10n.contractRowAddress,
      values: [
        for (final item in items) ...[
          isSingle
              ? contractStreetLine(item)
              : l10n.contractNamedLine(
                  item.dependentName,
                  contractStreetLine(item),
                ),
          contractPlaceLine(item),
        ],
      ],
    ),
  ];
}

String contractStreetLine(ContractItem item) {
  return joinPostalStreetLine(
    street: item.pickupStreet,
    number: item.pickupNumber,
    complement: item.pickupComplement,
  );
}

String contractPlaceLine(ContractItem item) {
  return [
    ?item.pickupNeighborhood,
    item.pickupCityName,
  ].where((part) => part.trim().isNotEmpty).join(' · ');
}

ClockTime? _timeOf(List<ScheduleSlot> slots, Weekday day, RouteLeg leg) {
  for (final slot in slots) {
    if (slot.weekday == day && slot.leg == leg) return slot.pickupTime;
  }
  return null;
}

// One row per weekday with a trip, in week order.
List<ContractScheduleDay> contractScheduleDays(
  AppLocalizations l10n,
  List<ScheduleSlot> slots,
) {
  String? labelOf(ClockTime? time) {
    return time == null ? null : formatClockTime(time);
  }

  return [
    for (final day in Weekday.values)
      if (slots.any((slot) => slot.weekday == day))
        ContractScheduleDay(
          day: weekdayShortLabel(l10n, day),
          outbound: labelOf(_timeOf(slots, day, RouteLeg.outbound)),
          homebound: labelOf(_timeOf(slots, day, RouteLeg.homebound)),
        ),
  ];
}
