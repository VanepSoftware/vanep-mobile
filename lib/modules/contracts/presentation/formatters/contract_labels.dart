import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/van_trip.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_students_view.dart';

String contractActionLabel(AppLocalizations l10n, ContractAction action) {
  return switch (action) {
    ContractAction.review => l10n.contractReviewAndSign,
    ContractAction.reopenSigning => l10n.contractReopenSigning,
    ContractAction.refresh => l10n.contractRefresh,
    ContractAction.talkToSupport => l10n.contractTalkToSupport,
    ContractAction.openPersonalData => l10n.contractChangeEmail,
    ContractAction.talk => l10n.contractTalk,
    ContractAction.call => l10n.contractCall,
    ContractAction.seeOtherParty => l10n.contractSeeDriver,
    ContractAction.seeVan => l10n.contractSeeVan,
    ContractAction.seeVans => l10n.contractCancelledSeeVans,
    ContractAction.seeVanStudents => l10n.contractSeeVanStudents,
    ContractAction.seeNegotiations => l10n.contractCancelledSeeNegotiations,
    ContractAction.seeTodayRoute => l10n.contractTodayRoute,
    ContractAction.searchDriver => l10n.contractCancelledSearchDriver,
    ContractAction.requestQuote => l10n.contractRequestNewQuote,
    ContractAction.requestChange => l10n.contractRequestChange,
    ContractAction.seeInstallments => l10n.contractSeeInstallments,
    ContractAction.seeContract => l10n.contractSeeContract,
    ContractAction.openClauses => l10n.contractClausesRow,
    ContractAction.openPdf => l10n.contractPdfRow,
    ContractAction.refuse => l10n.contractRefuse,
    ContractAction.cancel => l10n.contractCancel,
  };
}

IconData contractActionIcon(ContractAction action) {
  return switch (action) {
    ContractAction.review => Icons.draw_outlined,
    ContractAction.reopenSigning => Icons.open_in_new,
    ContractAction.refresh => Icons.refresh,
    ContractAction.talkToSupport => Icons.support_agent,
    ContractAction.openPersonalData => Icons.edit_outlined,
    ContractAction.talk => Icons.chat_bubble_outline,
    ContractAction.call => Icons.call_outlined,
    ContractAction.seeOtherParty => Icons.person_outline,
    ContractAction.seeVan ||
    ContractAction.seeVans => Icons.airport_shuttle_outlined,
    ContractAction.seeVanStudents => Icons.groups_outlined,
    ContractAction.seeNegotiations => Icons.handshake_outlined,
    ContractAction.seeTodayRoute => Icons.route_outlined,
    ContractAction.searchDriver => Icons.search,
    ContractAction.requestQuote => Icons.request_quote_outlined,
    ContractAction.requestChange => Icons.edit_document,
    ContractAction.seeInstallments => Icons.payments_outlined,
    ContractAction.seeContract => Icons.receipt_long_outlined,
    ContractAction.openClauses => Icons.checklist,
    ContractAction.openPdf => Icons.picture_as_pdf_outlined,
    ContractAction.refuse || ContractAction.cancel => Icons.block,
  };
}

// "Pedro" or "Pedro e Ana": the first names of the students, in a sentence.
String contractStudentsOf(AppLocalizations l10n, Contract contract) {
  return joinFirstNames(l10n, [
    for (final item in contract.items) item.dependentName,
  ]);
}

// "O prazo é sábado, 05/12, às 14:30." and, in the last hours, how many are
// left.
ContractDeadlineView contractDeadlineViewOf(
  AppLocalizations l10n, {
  required DateTime now,
  required DateTime deadline,
}) {
  final isUrgent = isDeadlineUrgent(now, deadline);
  return ContractDeadlineView(
    isUrgent: isUrgent,
    text: isUrgent
        ? l10n.contractDeadlineHoursLeft(
            wholeHoursLeft(now, deadline) ?? 0,
            formatTimeOfInstant(l10n, deadline),
          )
        : l10n.contractDeadlineBy(formatWeekdayAndTime(l10n, deadline)),
  );
}

String formatTimeOfInstant(AppLocalizations l10n, DateTime instant) =>
    DateFormat.Hm(l10n.localeName).format(instant.toLocal());

// "sábado, 05/12, às 14:30".
String formatWeekdayAndTime(AppLocalizations l10n, DateTime instant) {
  return l10n.contractWeekdayDateAndTime(
    DateFormat.EEEE(l10n.localeName).format(instant.toLocal()),
    formatDayAndMonth(l10n, instant),
    formatTimeOfInstant(l10n, instant),
  );
}

VanepTimelineEntry acceptedStepOf(AppLocalizations l10n, Contract contract) {
  return VanepTimelineEntry(
    label: l10n.contractStepAccepted,
    date: formatDayAndMonth(l10n, contract.createdAt),
    state: VanepTimelineState.done,
  );
}

VanepTimelineEntry signedStepOf(
  AppLocalizations l10n, {
  required ContractViewer party,
  required ContractViewer viewer,
  required DateTime signedAt,
}) {
  return VanepTimelineEntry(
    label: party == viewer
        ? l10n.contractStepYouSigned
        : party == ContractViewer.driver
        ? l10n.contractStepDriverSigned
        : l10n.contractStepClientSigned,
    date: formatDayAndMonth(l10n, signedAt),
    state: VanepTimelineState.done,
  );
}

String signsStepLabelOf(
  AppLocalizations l10n, {
  required ContractViewer party,
  required ContractViewer viewer,
}) {
  if (party == viewer) return l10n.contractStepYouSign;
  return party == ContractViewer.driver
      ? l10n.contractStepDriverSigns
      : l10n.contractStepClientSigns;
}

DateTime? signedAtOf(Contract contract, ContractViewer party) =>
    party == ContractViewer.client
    ? contract.signature?.clientSignedAt
    : contract.signature?.driverSignedAt;

VanTrip? firstContractTripOf(Contract contract) =>
    findNextVanTrip(contract, contract.startsOn);

DateTime firstTripDayOf(Contract contract) =>
    firstContractTripOf(contract)?.day ?? contract.startsOn;

String contractPeriodOf(AppLocalizations l10n, Contract contract) =>
    formatCalendarRange(l10n, contract.startsOn, contract.endsOn);

VanepInfoItem amountFactOf(AppLocalizations l10n, Contract contract) {
  return VanepInfoItem(
    label: l10n.contractRowAmount,
    value: formatInstallments(
      l10n,
      contract.installments,
      contract.installmentAmountCents,
    ),
  );
}

VanepInfoItem periodFactOf(AppLocalizations l10n, Contract contract) {
  return VanepInfoItem(
    label: l10n.contractRowPeriod,
    value: contractPeriodOf(l10n, contract),
  );
}

VanepInfoItem? enrollmentFeeFactOf(
  AppLocalizations l10n,
  ContractSummary? summary,
) {
  final fee = summary?.enrollmentFeeCents;
  if (fee == null) return null;
  return VanepInfoItem(
    label: l10n.contractRowEnrollmentFee,
    value: formatMoney(l10n, fee),
  );
}

List<ContractStudentRow> studentRowsOf(
  ContractPageInput input, {
  bool showsClient = false,
}) {
  return [
    for (final student in contractStudentsViewOf(
      input.l10n,
      input.contract,
      input.viewer,
    ))
      ContractStudentRow(
        student: student,
        caption: showsClient ? input.contract.clientName : student.ageLabel,
      ),
  ];
}

// Without a PDF the contract has no row for it.
ContractPdfRow? pdfRowOf(AppLocalizations l10n, Contract contract) {
  if (contract.signature?.signedPdfSha256 != null) {
    return ContractPdfRow(label: l10n.contractSignedPdfRow);
  }
  return contract.document?.readyVersion == null
      ? null
      : ContractPdfRow(label: l10n.contractPdfRow);
}

// "Master 2019", or only the model when the year is unknown.
String vehicleLabelOf(ContractVehicle vehicle) =>
    [vehicle.model, ?vehicle.manufactureYear].join(' ');
