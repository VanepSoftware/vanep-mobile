import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/phone/phone_call_launcher.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/van_trip.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_students_view.dart';

// A contract that both signed, or that the team closed after that.
ContractPageView termPageViewOf(ContractPageInput input) {
  final contract = input.contract;
  final phase = contractPhaseOf(
    status: contract.status,
    startsOn: contract.startsOn,
    today: input.now,
  );
  return switch (phase) {
    ContractPhase.upcoming when contract.status == ContractStatus.signed =>
      signedPageViewOf(input),
    ContractPhase.startsToday || ContractPhase.inForce
        when contract.status != ContractStatus.suspended =>
      inForcePageViewOf(input),
    _ => haltedPageViewOf(input),
  };
}

ContractPageView signedPageViewOf(ContractPageInput input) {
  return ContractPageView(
    isClosable: true,
    hero: ContractHeroView(
      illustration: VanepIllustrationAsset.contractSigned,
      title: input.l10n.contractSignedTitle,
    ),
    firstTrip: firstTripViewOf(input),
    party: input.isClient ? driverPartyOf(input) : null,
    partyRows: input.isClient
        ? const []
        : studentRowsOf(input, showsClient: true),
    footer: ContractFooterView(
      primary: input.isClient
          ? ContractAction.seeVan
          : ContractAction.seeVanStudents,
      tertiary: ContractAction.seeContract,
    ),
  );
}

ContractPageView inForcePageViewOf(ContractPageInput input) {
  final l10n = input.l10n;
  final contract = input.contract;
  final awaitsFirstTrip =
      input.isClient &&
      firstContractTripOf(contract) != null &&
      daysUntilStart(startsOn: firstTripDayOf(contract), today: input.now) >= 0;
  final hasPhone = callablePhoneOf(contract.clientPhone) != null;
  return ContractPageView(
    party: partyOf(input),
    firstTrip: awaitsFirstTrip ? firstTripViewOf(input) : null,
    payment: awaitsFirstTrip
        ? null
        : ContractPaymentView(
            amount: formatMoney(l10n, contract.installmentAmountCents),
            dueDay: l10n.contractPaymentDueDay(contract.dueDay),
          ),
    shortcuts: [
      ContractAction.talk,
      if (input.isClient) ContractAction.seeTodayRoute,
      if (!input.isClient && hasPhone) ContractAction.call,
      ContractAction.requestChange,
      if (pdfRowOf(l10n, contract) != null) ContractAction.openPdf,
    ],
    rows: [
      ...termStudentRowsOf(input),
      if (input.summary != null) const ContractClausesRow(),
    ],
    closing: ContractAction.cancel,
  );
}

// Suspended, terminated, ended, or a status the app does not know: the terms
// stay readable.
ContractPageView haltedPageViewOf(ContractPageInput input) {
  final l10n = input.l10n;
  final contract = input.contract;
  final isEnded = contract.status == ContractStatus.ended;
  final isSuspended = contract.status == ContractStatus.suspended;
  final students = contractStudentsOf(l10n, contract);
  final count = contract.items.length;
  return ContractPageView(
    showsChat: true,
    party: partyOf(input),
    facts: termFactsOf(input),
    rows: termRowsOf(input, termStudentRowsOf(input)),
    endNote: isEnded
        ? ContractNoteView(
            input.isClient
                ? l10n.contractEndedClientNotice(count, students)
                : l10n.contractEndedDriverNotice(count, students),
          )
        : null,
    footer: isSuspended
        ? const ContractFooterView(primary: ContractAction.talk)
        : isEnded && input.isClient
        ? const ContractFooterView(primary: ContractAction.requestQuote)
        : null,
  );
}

ContractPageView readOnlyPageViewOf(ContractPageInput input) {
  return ContractPageView(
    facts: termFactsOf(input),
    rows: termRowsOf(input, studentRowsOf(input, showsClient: !input.isClient)),
  );
}

List<VanepInfoItem> termFactsOf(ContractPageInput input) {
  return [
    amountFactOf(input.l10n, input.contract),
    ?enrollmentFeeFactOf(input.l10n, input.summary),
    periodFactOf(input.l10n, input.contract),
  ];
}

List<ContractRowView> termRowsOf(
  ContractPageInput input,
  List<ContractRowView> studentRows,
) {
  return [
    ...studentRows,
    if (input.summary != null) const ContractClausesRow(),
    ?pdfRowOf(input.l10n, input.contract),
  ];
}

// The driver's header already names the student when there is only one.
List<ContractRowView> termStudentRowsOf(ContractPageInput input) {
  if (input.isClient || input.contract.items.length != 1) {
    return studentRowsOf(input);
  }
  return [
    ContractScheduleRow(
      contractStudentsViewOf(input.l10n, input.contract, input.viewer).single,
    ),
  ];
}

ContractPartyView partyOf(ContractPageInput input) {
  final status = termStatusOf(input.l10n, input.contract);
  if (input.isClient) return driverPartyOf(input, status: status);
  final contract = input.contract;
  return ContractPartyView(
    name: contract.items.length == 1
        ? contract.items.single.dependentName
        : contractStudentsOf(input.l10n, contract),
    caption: contract.clientName,
    plate: contract.vehicle?.plate,
    status: status,
  );
}

ContractPartyView driverPartyOf(
  ContractPageInput input, {
  ContractStatusView? status,
}) {
  final vehicle = input.contract.vehicle;
  return ContractPartyView(
    name: input.contract.driverName,
    caption: vehicle == null ? null : vehicleLabelOf(vehicle),
    plate: vehicle?.plate,
    status: status,
  );
}

ContractStatusView termStatusOf(AppLocalizations l10n, Contract contract) {
  final end = formatCalendarDate(l10n, contract.endsOn);
  return switch (contract.status) {
    ContractStatus.suspended => ContractStatusView(
      icon: Icons.pause_circle,
      label: l10n.contractStatusSuspended,
      tone: ContractTone.attention,
      date: l10n.contractUntil(end),
    ),
    ContractStatus.terminated => ContractStatusView(
      icon: Icons.cancel,
      label: l10n.contractStatusTerminated,
      tone: ContractTone.negative,
    ),
    ContractStatus.ended => ContractStatusView(
      icon: Icons.event_available_outlined,
      label: l10n.contractStatusEnded,
      tone: ContractTone.neutral,
      date: l10n.contractEndedOn(end),
    ),
    ContractStatus.superseded => ContractStatusView(
      icon: Icons.history,
      label: l10n.contractStatusSuperseded,
      tone: ContractTone.neutral,
    ),
    null => ContractStatusView(
      icon: Icons.help_outline,
      label: l10n.contractStatusUnknown,
      tone: ContractTone.neutral,
    ),
    _ => ContractStatusView(
      icon: Icons.check_circle,
      label: l10n.contractStatusActive,
      tone: ContractTone.positive,
      date: l10n.contractUntil(end),
    ),
  };
}

ContractFirstTripView firstTripViewOf(ContractPageInput input) {
  final l10n = input.l10n;
  final trip = firstContractTripOf(input.contract);
  final day = firstTripDayOf(input.contract);
  final daysLeft = daysUntilStart(startsOn: day, today: input.now);
  final date = formatDayAndShortMonth(l10n, day);
  final isToday = daysLeft == 0;
  final time = trip == null ? null : formatClockTime(trip.time);
  return ContractFirstTripView(
    day: isToday ? l10n.contractToday : date,
    countdown: isToday ? null : l10n.contractDaysUntilStart(daysLeft),
    caption: input.isClient && time != null
        ? l10n.contractTripDayAndTime(
            isToday
                ? date
                : weekdayLabel(l10n, Weekday.values[day.weekday - 1]),
            time,
          )
        : toBeginningOfSentenceCase(
            DateFormat.EEEE(l10n.localeName).format(day),
          ),
    route: input.isClient && trip != null ? tripRouteOf(l10n, trip) : null,
  );
}

ContractTripRouteView tripRouteOf(AppLocalizations l10n, VanTrip trip) {
  return ContractTripRouteView(
    leg: trip.leg,
    students: joinFirstNames(l10n, trip.dependentNames),
    school: trip.stops.length == 1 ? trip.stops.single.schoolName : null,
  );
}
