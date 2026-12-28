import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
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
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_refusal_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

enum ContractCancelledCase {
  otherRefused,
  youRefused,
  yourDeadline,
  otherDeadline,
  slotTaken,
  contractedElsewhere,
  byVanep,
  unknown,
}

// What stands beside the title of the reason card: the avatar of whoever
// refused, you included, an icon for a deadline, a seat, another contract or
// an unknown reason, or the Vanep mark.
enum ContractCancelledReasonMark {
  person,
  deadline,
  seat,
  otherContract,
  vanep,
  unknown,
}

enum ContractCancelledNextMark { search, info, quote, vans, seat, support }

enum ContractCancelledAction {
  searchDriver,
  searchDrivers,
  requestQuote,
  seeVans,
  seeContracts,
  seeNegotiations,
  talkToVanep,
}

// The main information of the page: who cancelled and why, and that the
// contract no longer binds anyone.
class ContractCancelledReasonView extends Equatable {
  const ContractCancelledReasonView({
    required this.title,
    required this.validity,
    required this.mark,
    this.personName,
    this.caption,
    this.reason,
  });

  final ContractCancelledReasonMark mark;

  // Whoever refused, for the avatar of the person mark.
  final String? personName;

  final String title;

  final String? caption;

  // The reason as the person who refused picked it, or the taken seat. The
  // text of "Outro" only the Vanep team reads, so it has none.
  final String? reason;

  final String validity;

  @override
  List<Object?> get props => [
    mark,
    personName,
    title,
    caption,
    reason,
    validity,
  ];
}

class ContractCancelledView extends Equatable {
  const ContractCancelledView({
    required this.cancelledCase,
    required this.reason,
    required this.lines,
    required this.partyName,
    required this.partyCaption,
    required this.summaryRows,
    required this.nextStep,
    required this.nextStepMark,
    required this.actions,
  });

  final ContractCancelledCase cancelledCase;

  final ContractCancelledReasonView reason;

  final List<ContractTimelineLineView> lines;

  final String partyName;

  final String? partyCaption;

  final List<ContractDetailRow> summaryRows;

  final String? nextStep;

  final ContractCancelledNextMark nextStepMark;

  final List<ContractCancelledAction> actions;

  @override
  List<Object?> get props => [
    cancelledCase,
    reason,
    lines,
    partyName,
    partyCaption,
    summaryRows,
    nextStep,
    nextStepMark,
    actions,
  ];
}

// Without a signature (a contract of the admin's), the VAN-31 detail stays.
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
  final refusedBy = refusingParty(signature);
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
    ContractCancelReason.contractedElsewhere =>
      ContractCancelledCase.contractedElsewhere,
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
  final vehicle = summary?.vehicle;
  return ContractCancelledView(
    cancelledCase: cancelledCase,
    reason: cancelledReasonOf(
      l10n,
      cancelledCase: cancelledCase,
      contract: contract,
      signature: signature,
      viewer: viewer,
    ),
    lines: cancelledLinesOf(
      l10n,
      contract: contract,
      signature: signature,
      viewer: viewer,
    ),
    partyName: partyNameOf(contract, otherPartyOf(viewer)),
    partyCaption: isClient
        ? (vehicle == null
              ? null
              : l10n.contractVanLine(vehicle.model, vehicle.plate))
        : l10n.contractPartyClient,
    summaryRows: contractOverviewRowsOf(l10n, contract),
    nextStep: cancelledNextStepOf(
      l10n,
      cancelledCase: cancelledCase,
      contract: contract,
      signature: signature,
      viewer: viewer,
    ),
    nextStepMark: cancelledNextStepMarkOf(cancelledCase, viewer),
    actions: cancelledActionsOf(cancelledCase, viewer),
  );
}

ContractCancelledReasonView cancelledReasonOf(
  AppLocalizations l10n, {
  required ContractCancelledCase cancelledCase,
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
}) {
  final otherName = partyNameOf(contract, otherPartyOf(viewer));
  final otherFirstName = firstNameOf(otherName);
  final refusal = switch (signature.refusalReason) {
    null || ContractRefusalReason.other => null,
    final reason => refusalReasonLabelOf(l10n, reason),
  };
  final validity = wasCancelledAfterSigning(signature)
      ? l10n.contractCancelledNoLongerValid
      : l10n.contractCancelledNotValid;
  final count = contract.items.length;
  final students = contractStudentsOf(l10n, contract);
  return switch (cancelledCase) {
    ContractCancelledCase.otherRefused => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.person,
      personName: otherName,
      title: l10n.contractCancelledReasonPartyRefused(otherFirstName),
      caption: viewer == ContractViewer.client ? l10n.contractYourDriver : null,
      reason: refusal,
      validity: validity,
    ),
    ContractCancelledCase.youRefused => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.person,
      personName: partyNameOf(contract, viewer),
      title: l10n.contractCancelledReasonYouRefused,
      reason: refusal,
      validity: validity,
    ),
    ContractCancelledCase.yourDeadline => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.deadline,
      title: l10n.contractCancelledStepYouMissed,
      validity: validity,
    ),
    ContractCancelledCase.otherDeadline => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.deadline,
      title: l10n.contractCancelledStepPartyMissed(otherFirstName),
      validity: validity,
    ),
    ContractCancelledCase.slotTaken => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.seat,
      title: l10n.contractCancelledReasonSeatTaken(count, students),
      reason: l10n.contractCancelledSlotTaken(count, students),
      validity: validity,
    ),
    ContractCancelledCase.contractedElsewhere =>
      viewer == ContractViewer.client
          ? ContractCancelledReasonView(
              mark: ContractCancelledReasonMark.otherContract,
              title: l10n.contractCancelledReasonContractedElsewhereClient,
              reason: l10n.contractCancelledDetailContractedElsewhereClient(
                count,
                students,
              ),
              validity: validity,
            )
          : ContractCancelledReasonView(
              mark: ContractCancelledReasonMark.otherContract,
              title: l10n.contractCancelledReasonContractedElsewhereDriver,
              reason: l10n.contractCancelledDetailContractedElsewhereDriver(
                contract.clientName,
              ),
              validity: validity,
            ),
    ContractCancelledCase.byVanep => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.vanep,
      title: l10n.contractCancelledReasonByVanep,
      validity: validity,
    ),
    ContractCancelledCase.unknown => ContractCancelledReasonView(
      mark: ContractCancelledReasonMark.unknown,
      title: l10n.contractCancelledUnknown,
      validity: validity,
    ),
  };
}

List<ContractTimelineLineView> cancelledLinesOf(
  AppLocalizations l10n, {
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
}) {
  final finalLine = switch (signature.cancelReason) {
    ContractCancelReason.slotTaken => l10n.contractCancelledStepSlotTaken,
    ContractCancelReason.contractedElsewhere =>
      viewer == ContractViewer.client
          ? l10n.contractCancelledStepContractedElsewhereClient
          : l10n.contractCancelledStepContractedElsewhereDriver,
    ContractCancelReason.adminCancelled => l10n.contractCancelledStepByVanep,
    _ => null,
  };
  return [
    ContractTimelineLineView(
      label: l10n.contractTimelineStepAccepted,
      state: ContractTimelineStepState.done,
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
      ContractTimelineLineView(
        label: finalLine,
        state: ContractTimelineStepState.failed,
        isEmphasized: true,
      ),
  ];
}

ContractTimelineLineView cancelledPartyLineOf(
  AppLocalizations l10n, {
  required ContractViewer party,
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
}) {
  final isViewer = party == viewer;
  final firstName = firstNameOf(partyNameOf(contract, party));
  final signedAt = signedAtOf(signature, party);
  final signatureLabel = timelineSignatureStepLabelOf(
    l10n,
    party: party,
    viewer: viewer,
  );
  if (signedAt != null) {
    return ContractTimelineLineView(
      label: signatureLabel,
      state: ContractTimelineStepState.done,
      detail: formatDayAndTime(l10n, signedAt),
    );
  }
  // The reason is on the reason card, not repeated here.
  if (refusingParty(signature) == party) {
    return ContractTimelineLineView(
      label: isViewer
          ? l10n.contractCancelledStepYouRefused
          : l10n.contractCancelledStepPartyRefused(firstName),
      state: ContractTimelineStepState.failed,
    );
  }
  if (missedDeadlineParty(signature) == party) {
    return ContractTimelineLineView(
      label: isViewer
          ? l10n.contractCancelledStepYouMissed
          : l10n.contractCancelledStepPartyMissed(firstName),
      state: ContractTimelineStepState.failed,
    );
  }
  return ContractTimelineLineView(
    label: signatureLabel,
    state: ContractTimelineStepState.skipped,
  );
}

String? cancelledNextStepOf(
  AppLocalizations l10n, {
  required ContractCancelledCase cancelledCase,
  required Contract contract,
  required ContractSignature signature,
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
      ContractCancelledCase.contractedElsewhere => null,
      ContractCancelledCase.byVanep ||
      ContractCancelledCase.unknown => l10n.contractCancelledNextClientVanep,
    };
  }
  return switch (cancelledCase) {
    ContractCancelledCase.otherRefused =>
      l10n.contractCancelledNextDriverSeatFree(count, students),
    ContractCancelledCase.youRefused
        when signature.refusalReason == ContractRefusalReason.other =>
      l10n.contractCancelledNextDriverYouRefusedOther(client),
    ContractCancelledCase.youRefused =>
      l10n.contractCancelledNextDriverYouRefused(client),
    ContractCancelledCase.yourDeadline =>
      l10n.contractCancelledNextDriverYourDeadline(client),
    ContractCancelledCase.otherDeadline =>
      l10n.contractCancelledNextDriverOtherDeadline(count, students, client),
    ContractCancelledCase.slotTaken =>
      l10n.contractCancelledNextDriverSlotTaken(students),
    ContractCancelledCase.contractedElsewhere =>
      l10n.contractCancelledNextDriverContractedElsewhere,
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
    ContractCancelledCase.contractedElsewhere =>
      isClient
          ? ContractCancelledNextMark.info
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
    ContractCancelledCase.contractedElsewhere => const [
      ContractCancelledAction.seeContracts,
    ],
    ContractCancelledCase.otherRefused ||
    ContractCancelledCase.byVanep ||
    ContractCancelledCase.unknown => const [
      ContractCancelledAction.searchDriver,
      ContractCancelledAction.talkToVanep,
    ],
  };
}
