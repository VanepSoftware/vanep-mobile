import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_cancelled_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

enum ContractSignedAction { talkToDriver, seeVanStudents }

class ContractSignedStepView extends Equatable {
  const ContractSignedStepView({required this.label, this.detail});

  final String label;

  final String? detail;

  @override
  List<Object?> get props => [label, detail];
}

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
    this.signedPdfVersion,
  });

  // The calendar tile: "fev" over "1".
  final String startMonth;

  final String startDay;

  // "Segunda, 1º de fevereiro".
  final String startDate;

  final String partyTitle;

  final String partyName;

  final String? partyCaption;

  final List<ContractSignedStepView> steps;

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
}) {
  final signature = contract.signature;
  if (signature == null || signatureView != ContractSignatureView.signed) {
    return null;
  }
  final isClient = viewer == ContractViewer.client;
  final vehicle = summary?.vehicle;
  final startsOn = contract.startsOn;
  return ContractSignedView(
    startMonth: formatShortMonth(l10n, startsOn),
    startDay: '${startsOn.day}',
    startDate: formatWeekdayDayAndMonth(l10n, startsOn),
    partyTitle: isClient ? l10n.contractYourDriver : l10n.contractPartyClient,
    partyName: partyNameOf(contract, otherPartyOf(viewer)),
    partyCaption: isClient
        ? (vehicle == null
              ? null
              : l10n.contractVanLine(vehicle.model, vehicle.plate))
        : l10n.contractSignedClientCaption(contractStudentsOf(l10n, contract)),
    steps: [
      ContractSignedStepView(
        label: l10n.contractCancelledStepAccepted,
        detail: formatDayAndTime(l10n, contract.createdAt),
      ),
      for (final party in ContractViewer.values)
        if (signedAtOf(contract, party) case final signedAt?)
          ContractSignedStepView(
            label: party == viewer
                ? l10n.contractSignatureYouSigned
                : l10n.contractSignaturePartySigned(
                    partyNameOf(contract, party),
                  ),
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

DateTime? signedAtOf(Contract contract, ContractViewer party) {
  final signature = contract.signature;
  return party == ContractViewer.client
      ? signature?.clientSignedAt
      : signature?.driverSignedAt;
}
