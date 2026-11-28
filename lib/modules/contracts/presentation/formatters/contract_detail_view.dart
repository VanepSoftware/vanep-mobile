import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/legs_summary.dart';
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

class ContractStudentLine extends Equatable {
  const ContractStudentLine({required this.title, required this.subtitle});

  final String title;

  final String subtitle;

  @override
  List<Object?> get props => [title, subtitle];
}

class ContractStudentCard extends Equatable {
  const ContractStudentCard({
    required this.name,
    required this.subtitle,
    required this.rows,
  });

  final String name;

  final String subtitle;

  final List<ContractDetailRow> rows;

  @override
  List<Object?> get props => [name, subtitle, rows];
}

class ContractDetailView extends Equatable {
  const ContractDetailView({
    required this.caption,
    required this.childrenNames,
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
  });

  final String caption;

  final String childrenNames;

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

  @override
  List<Object?> get props => [
    caption,
    childrenNames,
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
  bool isDocumentSlow = false,
}) {
  final children = contractChildrenNames(l10n, contract);
  final isAwaiting = contract.status == ContractStatus.awaitingSignatures;
  final isClient = viewer == ContractViewer.client;
  final document = contractDocumentViewOf(
    contract.document,
    isSlow: isDocumentSlow,
  );
  final isDocumentInProgress = document.isInProgress;
  return ContractDetailView(
    caption: l10n.contractDetailCaption(
      children,
      isClient ? contract.driverName : contract.clientName,
    ),
    childrenNames: children,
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
    showsSignActions:
        isClient && isAwaiting && document == ContractDocumentView.ready,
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
    documentNotice: isClient ? clientDocumentNoticeOf(l10n, document) : null,
    documentFooter: isClient && isAwaiting
        ? clientDocumentFooterOf(l10n, document)
        : null,
    boardingNote: isClient ? null : l10n.contractBoardingFullAddressNote,
    clausesHint: isClient ? null : l10n.contractClausesRowHint,
    pdfLabel: isClient ? l10n.contractPdfRow : l10n.contractFullPdfRow,
    pdfHint: isClient ? null : l10n.contractFullPdfRowHint,
  );
}

String contractChildrenNames(AppLocalizations l10n, Contract contract) {
  return joinFirstNames(l10n, [
    for (final item in contract.items) item.dependentName,
  ]);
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
        title: l10n.contractStudentLine(
          firstNameOf(item.dependentName),
          item.schoolName,
        ),
        subtitle: contractDaysLabel(l10n, item.slots, namesRoundTrip: true),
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
        name: firstNameOf(item.dependentName),
        subtitle: contractSchoolAndShift(l10n, item),
        rows: [
          ContractDetailRow(
            label: l10n.contractRowDays,
            values: [contractDaysLabel(l10n, item.slots)],
          ),
          ContractDetailRow(
            label: l10n.contractBoardingTitle,
            values: [contractStreetLine(item)],
          ),
          if (contractPickupLines(l10n, item.slots) case final lines
              when lines.isNotEmpty)
            ContractDetailRow(label: l10n.contractRowPickup, values: lines),
        ],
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
                  firstNameOf(item.dependentName),
                  contractStreetLine(item),
                ),
          contractPlaceLine(item),
        ],
      ],
    ),
    ContractDetailRow(
      label: l10n.contractRowPickup,
      values: [
        for (final item in items)
          for (final line in contractPickupLines(l10n, item.slots))
            isSingle
                ? line
                : l10n.contractNamedLine(firstNameOf(item.dependentName), line),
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

// "Seg a sex", or "Seg a sex · quarta só ida" when some days miss one leg.
String contractDaysLabel(
  AppLocalizations l10n,
  List<ScheduleSlot> slots, {
  bool namesRoundTrip = false,
}) {
  final legsByDay = <Weekday, Set<RouteLeg>>{};
  for (final slot in slots) {
    legsByDay.putIfAbsent(slot.weekday, () => {}).add(slot.leg);
  }
  final days = [
    for (final day in Weekday.values)
      if (legsByDay.containsKey(day)) day,
  ];
  final summary = summarizeSlots(slots);
  final parts = [formatWeekdayList(l10n, days)];
  if (summary == LegsSummary.mixed) {
    for (final day in days) {
      final legs = legsByDay[day]!;
      if (legs.length == 2) continue;
      final dayName = weekdayLabel(l10n, day).toLowerCase();
      parts.add(
        legs.contains(RouteLeg.outbound)
            ? l10n.contractDaysOutboundOnly(dayName)
            : l10n.contractDaysHomeboundOnly(dayName),
      );
    }
  } else if (summary != null &&
      (namesRoundTrip || summary != LegsSummary.roundTrip)) {
    parts.add(legsSummaryLabel(l10n, summary));
  }
  return parts.join(' · ');
}

List<String> contractPickupLines(
  AppLocalizations l10n,
  List<ScheduleSlot> slots,
) {
  final outbound = [
    for (final day in Weekday.values)
      for (final slot in slots)
        if (slot.weekday == day && slot.leg == RouteLeg.outbound) slot,
  ];
  final times = {for (final slot in outbound) slot.pickupTime};
  if (times.length == 1) {
    return [l10n.contractPickupTime(formatClockTime(times.single))];
  }
  return [
    for (final slot in outbound)
      l10n.contractPickupTimeOfDay(
        weekdayShortLabel(l10n, slot.weekday),
        formatClockTime(slot.pickupTime),
      ),
  ];
}
