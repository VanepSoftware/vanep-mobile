import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

enum ContractSignedAction { talkToDriver, seeVanStudents }

class ContractSignedView extends Equatable {
  const ContractSignedView({
    required this.startMonth,
    required this.startDay,
    required this.startDate,
    required this.partyTitle,
    required this.partyName,
    required this.partyCaption,
    required this.steps,
    required this.overviewRows,
    required this.primaryAction,
    this.startNote,
    this.signedPdfVersion,
  });

  // The calendar tile: "fev" over "1".
  final String startMonth;

  final String startDay;

  // "Segunda, 1º de fevereiro".
  final String startDate;

  // Before the start: the countdown for the client, the first day on the
  // route for the driver.
  final String? startNote;

  final String partyTitle;

  final String partyName;

  final String? partyCaption;

  final List<ContractTimelineLineView> steps;

  final List<ContractDetailRow> overviewRows;

  final ContractSignedAction primaryAction;

  // Null for a contract signed before the electronic signature, which keeps
  // its original PDF (D10).
  final String? signedPdfVersion;

  @override
  List<Object?> get props => [
    startMonth,
    startDay,
    startDate,
    startNote,
    partyTitle,
    partyName,
    partyCaption,
    steps,
    overviewRows,
    primaryAction,
    signedPdfVersion,
  ];
}

// The signed contract has a page of its own, on the same states where the
// detail used to show its green card (D9).
ContractSignedView? contractSignedViewOf(
  AppLocalizations l10n, {
  required ContractSignatureView signatureView,
  required Contract contract,
  required ContractSummary? summary,
  required ContractViewer viewer,
  required DateTime today,
}) {
  final signature = contract.signature;
  if (signature == null || signatureView != ContractSignatureView.signed) {
    return null;
  }
  // Once the start comes, a signed contract still waiting for the API's daily
  // run reads as in force on the detail.
  final phase = contractPhaseOf(
    status: contract.status,
    startsOn: contract.startsOn,
    today: today,
  );
  if (phase != ContractPhase.upcoming) return null;
  final isClient = viewer == ContractViewer.client;
  final vehicle = summary?.vehicle;
  final startsOn = contract.startsOn;
  return ContractSignedView(
    startMonth: formatShortMonth(l10n, startsOn),
    startDay: '${startsOn.day}',
    startDate: formatWeekdayDayAndMonth(l10n, startsOn),
    startNote: contractStartNoteOf(
      l10n,
      contract: contract,
      viewer: viewer,
      today: today,
    ),
    partyTitle: isClient ? l10n.contractYourDriver : l10n.contractPartyClient,
    partyName: partyNameOf(contract, otherPartyOf(viewer)),
    partyCaption: isClient
        ? (vehicle == null
              ? null
              : l10n.contractVanLine(vehicle.model, vehicle.plate))
        : l10n.contractSignedClientCaption(contractStudentsOf(l10n, contract)),
    steps: [
      ContractTimelineLineView(
        label: l10n.contractTimelineStepAccepted,
        state: ContractTimelineStepState.done,
        detail: formatDayAndTime(l10n, contract.createdAt),
      ),
      for (final party in ContractViewer.values)
        if (signedAtOf(signature, party) case final signedAt?)
          ContractTimelineLineView(
            label: party == viewer
                ? l10n.contractSignatureYouSigned
                : l10n.contractSignaturePartySigned(
                    partyNameOf(contract, party),
                  ),
            state: ContractTimelineStepState.done,
            detail: formatDayAndTime(l10n, signedAt),
          ),
    ],
    overviewRows: contractOverviewRowsOf(l10n, contract),
    primaryAction: isClient
        ? ContractSignedAction.talkToDriver
        : ContractSignedAction.seeVanStudents,
    signedPdfVersion: signature.signedPdfSha256,
  );
}

String? contractStartNoteOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractViewer viewer,
  required DateTime today,
}) {
  if (viewer == ContractViewer.client) {
    return l10n.contractDaysUntilStart(
      daysUntilStart(startsOn: contract.startsOn, today: today),
    );
  }
  final students = contractStudentsOf(l10n, contract);
  final count = contract.items.length;
  final shifts = firstDayShiftsOf(contract);
  // A start on a day without legs says nothing about the route.
  if (shifts.isEmpty) return null;
  return shifts.length == 1
      ? l10n.contractDriverJoinsRouteOnShift(
          count,
          students,
          contractShiftOf(l10n, shifts.single),
        )
      : l10n.contractDriverJoinsRoute(count, students);
}

// The shifts of the legs on the weekday of the start.
Set<OperationShift> firstDayShiftsOf(Contract contract) {
  final weekday = Weekday.values[contract.startsOn.weekday - 1];
  return {
    for (final item in contract.items)
      for (final slot in item.slots)
        if (slot.weekday == weekday) slot.shift,
  };
}

String contractShiftOf(AppLocalizations l10n, OperationShift shift) {
  return switch (shift) {
    OperationShift.morning => l10n.contractShiftOfMorning,
    OperationShift.afternoon => l10n.contractShiftOfAfternoon,
    OperationShift.night => l10n.contractShiftOfNight,
  };
}
