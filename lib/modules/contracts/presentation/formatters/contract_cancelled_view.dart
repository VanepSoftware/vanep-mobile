import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_refusal_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

enum ContractCancelledCase {
  otherRefused,
  youRefused,
  yourDeadline,
  otherDeadline,
  slotTaken,
  byVanep,
  unknown,
}

enum ContractCancelledLineMark { done, failed, notReached }

enum ContractCancelledNextMark { search, info, quote, vans, seat, support }

enum ContractCancelledAction {
  searchDriver,
  searchDrivers,
  requestQuote,
  seeVans,
  seeNegotiations,
  talkToVanep,
}

class ContractCancelledLineView extends Equatable {
  const ContractCancelledLineView({
    required this.label,
    required this.mark,
    this.detail,
    this.isEmphasized = false,
  });

  final String label;

  final ContractCancelledLineMark mark;

  final String? detail;

  final bool isEmphasized;

  @override
  List<Object?> get props => [label, mark, detail, isEmphasized];
}

class ContractCancelledView extends Equatable {
  const ContractCancelledView({
    required this.cancelledCase,
    required this.subtitle,
    required this.validityMessage,
    required this.lines,
    required this.partyName,
    required this.partyCaption,
    required this.summaryRows,
    required this.nextStep,
    required this.nextStepMark,
    required this.actions,
    this.signedPdfVersion,
  });

  final ContractCancelledCase cancelledCase;

  final String subtitle;

  final String validityMessage;

  final List<ContractCancelledLineView> lines;

  // The other party, by full name, at the top of the summary.
  final String partyName;

  final String? partyCaption;

  final List<ContractDetailRow> summaryRows;

  final String nextStep;

  final ContractCancelledNextMark nextStepMark;

  // The primary first; two at most.
  final List<ContractCancelledAction> actions;

  // Only the contract that was signed before the Vanep team cancelled it.
  final String? signedPdfVersion;

  @override
  List<Object?> get props => [
    cancelledCase,
    subtitle,
    validityMessage,
    lines,
    partyName,
    partyCaption,
    summaryRows,
    nextStep,
    nextStepMark,
    actions,
    signedPdfVersion,
  ];
}

// A contract cancelled without a signature (one of the admin's) keeps the
// detail of VAN-31.
bool isCancelledSignature(Contract contract) {
  final signature = contract.signature;
  return signature != null &&
      (signature.status == SignatureStatus.cancelled ||
          contract.status == ContractStatus.cancelled);
}

ContractCancelledCase contractCancelledCaseOf(
  ContractSignature signature,
  ContractViewer viewer,
) {
  final refusedBy = switch (signature.cancelReason) {
    ContractCancelReason.clientRefused => ContractViewer.client,
    ContractCancelReason.driverRefused => ContractViewer.driver,
    _ => null,
  };
  return switch (signature.cancelReason) {
    ContractCancelReason.clientRefused || ContractCancelReason.driverRefused
        when refusedBy == viewer =>
      ContractCancelledCase.youRefused,
    ContractCancelReason.clientRefused ||
    ContractCancelReason.driverRefused => ContractCancelledCase.otherRefused,
    ContractCancelReason.signatureExpired
        when missedDeadlineParty(signature) == viewer =>
      ContractCancelledCase.yourDeadline,
    ContractCancelReason.signatureExpired =>
      ContractCancelledCase.otherDeadline,
    ContractCancelReason.slotTaken => ContractCancelledCase.slotTaken,
    ContractCancelReason.adminCancelled => ContractCancelledCase.byVanep,
    null => ContractCancelledCase.unknown,
  };
}

ContractCancelledView? contractCancelledViewOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractSummary? summary,
  required ContractViewer viewer,
}) {
  final signature = contract.signature;
  if (signature == null || !isCancelledSignature(contract)) return null;
  final cancelledCase = contractCancelledCaseOf(signature, viewer);
  final isClient = viewer == ContractViewer.client;
  final afterSigning = wasCancelledAfterSigning(signature);
  final vehicle = summary?.vehicle;
  return ContractCancelledView(
    cancelledCase: cancelledCase,
    subtitle: cancelledSubtitleOf(
      l10n,
      cancelledCase: cancelledCase,
      contract: contract,
      signature: signature,
      viewer: viewer,
    ),
    validityMessage: afterSigning
        ? l10n.contractCancelledAfterSigningMessage
        : l10n.contractCancelledInvalidMessage,
    lines: cancelledLinesOf(
      l10n,
      contract: contract,
      signature: signature,
      viewer: viewer,
    ),
    partyName: isClient ? contract.driverName : contract.clientName,
    partyCaption: isClient
        ? (vehicle == null
              ? null
              : l10n.contractVanLine(vehicle.model, vehicle.plate))
        : l10n.contractPartyClient,
    summaryRows: cancelledSummaryRowsOf(l10n, contract),
    nextStep: cancelledNextStepOf(
      l10n,
      cancelledCase: cancelledCase,
      contract: contract,
      viewer: viewer,
    ),
    nextStepMark: cancelledNextStepMarkOf(cancelledCase, viewer),
    actions: cancelledActionsOf(cancelledCase, viewer),
    signedPdfVersion: afterSigning ? signature.signedPdfSha256 : null,
  );
}

String cancelledSubtitleOf(
  AppLocalizations l10n, {
  required ContractCancelledCase cancelledCase,
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
}) {
  final other = otherPartyOf(viewer);
  final otherFirstName = firstNameOf(partyNameOf(contract, other));
  final reason = signature.refusalReason;
  return switch (cancelledCase) {
    ContractCancelledCase.otherRefused => switch (reason == null
        ? null
        : refusalReasonVoiceOf(l10n, reason)) {
      final voice? => l10n.contractCancelledOtherRefused(otherFirstName, voice),
      null => l10n.contractCancelledOtherRefusedNoReason(otherFirstName),
    },
    ContractCancelledCase.youRefused =>
      reason == null || reason == ContractRefusalReason.other
          ? l10n.contractCancelledYouRefusedNoReason
          : l10n.contractCancelledYouRefused(
              refusalReasonLabelOf(l10n, reason),
            ),
    ContractCancelledCase.yourDeadline => l10n.contractCancelledYourDeadline,
    ContractCancelledCase.otherDeadline => l10n.contractCancelledOtherDeadline(
      otherFirstName,
    ),
    ContractCancelledCase.slotTaken => l10n.contractCancelledSlotTaken(
      contract.items.length,
      contractStudentsOf(l10n, contract),
    ),
    ContractCancelledCase.byVanep => switch (turnAtCancellationOf(signature)) {
      null => l10n.contractCancelledByVanep,
      final party when party == viewer =>
        l10n.contractCancelledByVanepBeforeYou,
      ContractViewer.driver => l10n.contractCancelledByVanepBeforeDriver,
      ContractViewer.client => l10n.contractCancelledByVanepBeforeClient,
    },
    ContractCancelledCase.unknown => l10n.contractCancelledUnknown,
  };
}

// Who was to sign when the contract fell: the client signs first.
ContractViewer? turnAtCancellationOf(ContractSignature signature) {
  if (signature.clientSignedAt == null) return ContractViewer.client;
  if (signature.driverSignedAt == null) return ContractViewer.driver;
  return null;
}

ContractViewer otherPartyOf(ContractViewer viewer) =>
    viewer == ContractViewer.client
    ? ContractViewer.driver
    : ContractViewer.client;

String partyNameOf(Contract contract, ContractViewer party) =>
    party == ContractViewer.client ? contract.clientName : contract.driverName;

List<ContractCancelledLineView> cancelledLinesOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
}) {
  final finalLine = switch (signature.cancelReason) {
    ContractCancelReason.slotTaken => l10n.contractCancelledStepSlotTaken,
    ContractCancelReason.adminCancelled => l10n.contractCancelledStepByVanep,
    _ => null,
  };
  return [
    ContractCancelledLineView(
      label: l10n.contractCancelledStepAccepted,
      mark: ContractCancelledLineMark.done,
      detail: formatDayAndTime(l10n, contract.createdAt),
    ),
    for (final party in ContractViewer.values)
      cancelledPartyLineOf(
        l10n,
        party: party,
        contract: contract,
        signature: signature,
        viewer: viewer,
      ),
    if (finalLine != null)
      ContractCancelledLineView(
        label: finalLine,
        mark: ContractCancelledLineMark.failed,
        isEmphasized: true,
      ),
  ];
}

ContractCancelledLineView cancelledPartyLineOf(
  AppLocalizations l10n, {
  required ContractViewer party,
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
}) {
  final isViewer = party == viewer;
  final firstName = firstNameOf(partyNameOf(contract, party));
  final signedAt = party == ContractViewer.client
      ? signature.clientSignedAt
      : signature.driverSignedAt;
  final signatureLabel = isViewer
      ? l10n.contractCancelledStepYourSignature
      : party == ContractViewer.driver
      ? l10n.contractCancelledStepDriverSignature
      : l10n.contractCancelledStepClientSignature;
  if (signedAt != null) {
    return ContractCancelledLineView(
      label: signatureLabel,
      mark: ContractCancelledLineMark.done,
      detail: formatDayAndTime(l10n, signedAt),
    );
  }
  final refusedBy = switch (signature.cancelReason) {
    ContractCancelReason.clientRefused => ContractViewer.client,
    ContractCancelReason.driverRefused => ContractViewer.driver,
    _ => null,
  };
  if (refusedBy == party) {
    final step = isViewer
        ? l10n.contractCancelledStepYouRefused
        : l10n.contractCancelledStepPartyRefused(firstName);
    final reason = signature.refusalReason;
    final reasonText = switch (reason) {
      null || ContractRefusalReason.other => null,
      _ when isViewer => refusalReasonLabelOf(l10n, reason),
      _ => switch (refusalReasonVoiceOf(l10n, reason)) {
        final voice? => capitalizedFirst(voice),
        null => null,
      },
    };
    return ContractCancelledLineView(
      label: reasonText == null
          ? step
          : l10n.contractCancelledStepWithReason(step, reasonText),
      mark: ContractCancelledLineMark.failed,
    );
  }
  if (missedDeadlineParty(signature) == party) {
    return ContractCancelledLineView(
      label: isViewer
          ? l10n.contractCancelledStepYouMissed
          : l10n.contractCancelledStepPartyMissed(firstName),
      mark: ContractCancelledLineMark.failed,
    );
  }
  return ContractCancelledLineView(
    label: signatureLabel,
    mark: ContractCancelledLineMark.notReached,
  );
}

List<ContractDetailRow> cancelledSummaryRowsOf(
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

String cancelledNextStepOf(
  AppLocalizations l10n, {
  required ContractCancelledCase cancelledCase,
  required Contract contract,
  required ContractViewer viewer,
}) {
  final count = contract.items.length;
  final students = contractStudentsOf(l10n, contract);
  final driver = firstNameOf(contract.driverName);
  final client = firstNameOf(contract.clientName);
  if (viewer == ContractViewer.client) {
    return switch (cancelledCase) {
      ContractCancelledCase.otherRefused =>
        l10n.contractCancelledNextClientOtherRefused(count, students),
      ContractCancelledCase.youRefused =>
        l10n.contractCancelledNextClientYouRefused(driver),
      ContractCancelledCase.yourDeadline =>
        l10n.contractCancelledNextClientYourDeadline(driver),
      ContractCancelledCase.otherDeadline =>
        l10n.contractCancelledNextClientOtherDeadline(count, students, driver),
      ContractCancelledCase.slotTaken =>
        l10n.contractCancelledNextClientSlotTaken(students),
      ContractCancelledCase.byVanep ||
      ContractCancelledCase.unknown => l10n.contractCancelledNextClientVanep,
    };
  }
  return switch (cancelledCase) {
    ContractCancelledCase.otherRefused =>
      l10n.contractCancelledNextDriverSeatFree(count, students),
    ContractCancelledCase.youRefused =>
      l10n.contractCancelledNextDriverYouRefused(client),
    ContractCancelledCase.yourDeadline =>
      l10n.contractCancelledNextDriverYourDeadline(client),
    ContractCancelledCase.otherDeadline =>
      l10n.contractCancelledNextDriverOtherDeadline(count, students, client),
    ContractCancelledCase.slotTaken =>
      l10n.contractCancelledNextDriverSlotTaken(students),
    ContractCancelledCase.byVanep || ContractCancelledCase.unknown =>
      l10n.contractCancelledNextDriverVanep(count, students),
  };
}

ContractCancelledNextMark cancelledNextStepMarkOf(
  ContractCancelledCase cancelledCase,
  ContractViewer viewer,
) {
  final isClient = viewer == ContractViewer.client;
  return switch (cancelledCase) {
    ContractCancelledCase.youRefused => ContractCancelledNextMark.info,
    ContractCancelledCase.yourDeadline =>
      isClient
          ? ContractCancelledNextMark.quote
          : ContractCancelledNextMark.info,
    ContractCancelledCase.otherRefused || ContractCancelledCase.otherDeadline =>
      isClient
          ? ContractCancelledNextMark.search
          : ContractCancelledNextMark.seat,
    ContractCancelledCase.slotTaken =>
      isClient
          ? ContractCancelledNextMark.vans
          : ContractCancelledNextMark.seat,
    ContractCancelledCase.byVanep ||
    ContractCancelledCase.unknown => ContractCancelledNextMark.support,
  };
}

List<ContractCancelledAction> cancelledActionsOf(
  ContractCancelledCase cancelledCase,
  ContractViewer viewer,
) {
  if (viewer == ContractViewer.driver) {
    return const [
      ContractCancelledAction.seeNegotiations,
      ContractCancelledAction.talkToVanep,
    ];
  }
  return switch (cancelledCase) {
    ContractCancelledCase.youRefused ||
    ContractCancelledCase.otherDeadline => const [
      ContractCancelledAction.searchDriver,
      ContractCancelledAction.requestQuote,
    ],
    ContractCancelledCase.yourDeadline => const [
      ContractCancelledAction.requestQuote,
      ContractCancelledAction.searchDrivers,
    ],
    ContractCancelledCase.slotTaken => const [
      ContractCancelledAction.seeVans,
      ContractCancelledAction.talkToVanep,
    ],
    ContractCancelledCase.otherRefused ||
    ContractCancelledCase.byVanep ||
    ContractCancelledCase.unknown => const [
      ContractCancelledAction.searchDriver,
      ContractCancelledAction.talkToVanep,
    ],
  };
}
