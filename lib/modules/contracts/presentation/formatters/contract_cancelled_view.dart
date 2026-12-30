import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_refusal_labels.dart';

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

// The signature can be cancelled a moment before the contract is.
bool isCancelledContract(Contract contract) =>
    contract.status == ContractStatus.cancelled ||
    contract.signature?.status == SignatureStatus.cancelled;

ContractCancelledCase contractCancelledCaseOf(
  ContractSignature? signature,
  ContractViewer viewer,
) {
  if (signature == null) return ContractCancelledCase.unknown;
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

ContractPageView cancelledPageViewOf(ContractPageInput input) {
  final l10n = input.l10n;
  final contract = input.contract;
  final cancelledCase = contractCancelledCaseOf(
    contract.signature,
    input.viewer,
  );
  return ContractPageView(
    hero: ContractHeroView(
      illustration: VanepIllustrationAsset.contractCancelled,
      title: l10n.contractCancelledTitle,
    ),
    closure: closureViewOf(input, cancelledCase),
    actions: cancelledActionsOf(cancelledCase, isClient: input.isClient),
    offersOtherProposals:
        input.isClient && cancelledCase == ContractCancelledCase.otherRefused,
    facts: [
      VanepInfoItem(
        label: input.isClient
            ? l10n.contractPartyDriver
            : l10n.contractPartyClient,
        value: input.isClient ? contract.driverName : contract.clientName,
      ),
      VanepInfoItem(
        label: l10n.contractRowStudents(contract.items.length),
        value: joinNames(l10n, [
          for (final item in contract.items) item.dependentName,
        ]),
      ),
      amountFactOf(l10n, contract),
      periodFactOf(l10n, contract),
      if (!input.isClient && isSeatWorthTelling(cancelledCase))
        VanepInfoItem(
          label: l10n.contractRowSeat,
          value: l10n.contractSeatFree,
        ),
    ],
    rows: [?pdfRowOf(l10n, contract)],
  );
}

// Whoever refused, or let the deadline pass, already knows the seat is free.
bool isSeatWorthTelling(ContractCancelledCase cancelledCase) =>
    cancelledCase != ContractCancelledCase.youRefused &&
    cancelledCase != ContractCancelledCase.yourDeadline;

ContractClosureView closureViewOf(
  ContractPageInput input,
  ContractCancelledCase cancelledCase,
) {
  final l10n = input.l10n;
  final contract = input.contract;
  final signature = contract.signature;
  final reason = signature?.refusalReason;
  final closedAt = contract.closedAt;
  final deadlineText = closedAt == null
      ? null
      : l10n.contractDeadlineEndedAt(
          formatDayAndMonth(l10n, closedAt),
          formatTimeOfInstant(l10n, closedAt),
        );
  final takenText = l10n.contractCancelledSlotTaken(
    contract.items.length,
    contractStudentsOf(l10n, contract),
  );
  return switch (cancelledCase) {
    ContractCancelledCase.otherRefused when input.isClient =>
      ContractClosureView(
        icon: Icons.event_busy_outlined,
        title: l10n.contractCancelledDriverUnavailable,
        text: driverRefusalTextOf(l10n, reason),
      ),
    ContractCancelledCase.otherRefused => ContractClosureView(
      icon: Icons.block,
      title: l10n.contractCancelledClientRefused,
      text: clientRefusalTextOf(l10n, reason),
    ),
    ContractCancelledCase.youRefused => ContractClosureView(
      icon: Icons.block,
      title: l10n.contractCancelledYouRefused,
      text: reason == null || reason == ContractRefusalReason.other
          ? null
          : '${refusalReasonLabelOf(l10n, reason)}.',
    ),
    ContractCancelledCase.yourDeadline => ContractClosureView(
      icon: Icons.timer_off_outlined,
      title: l10n.contractCancelledYouMissed,
      text: deadlineText,
    ),
    ContractCancelledCase.otherDeadline => ContractClosureView(
      icon: Icons.timer_off_outlined,
      title: input.isClient
          ? l10n.contractCancelledDriverMissed
          : l10n.contractCancelledClientMissed,
      text: deadlineText,
    ),
    ContractCancelledCase.slotTaken => ContractClosureView(
      icon: Icons.chair_outlined,
      title: l10n.contractCancelledSeatTaken,
      text: takenText,
    ),
    ContractCancelledCase.contractedElsewhere => ContractClosureView(
      icon: input.isClient
          ? Icons.receipt_long_outlined
          : Icons.handshake_outlined,
      title: input.isClient
          ? l10n.contractCancelledOtherSigned
          : l10n.contractCancelledFamilyChoseOther,
      text: takenText,
    ),
    ContractCancelledCase.byVanep => ContractClosureView(
      icon: Icons.admin_panel_settings_outlined,
      title: l10n.contractCancelledByVanep,
      text: signature != null && wasCancelledAfterSigning(signature)
          ? l10n.contractCancelledAfterSigning
          : l10n.contractCancelledAskSupport,
    ),
    ContractCancelledCase.unknown => ContractClosureView(
      icon: Icons.block,
      title: l10n.contractCancelledUnknown,
      text: l10n.contractCancelledNoReason,
    ),
  };
}

// What the client reads never puts the driver at fault.
String? driverRefusalTextOf(
  AppLocalizations l10n,
  ContractRefusalReason? reason,
) {
  return switch (reason) {
    ContractRefusalReason.cannotServeRoute =>
      l10n.contractDriverCannotServeRoute,
    ContractRefusalReason.noSeats => l10n.contractDriverHasNoSeats,
    ContractRefusalReason.wrongContractData => l10n.contractRefusedWrongData,
    _ => null,
  };
}

String? clientRefusalTextOf(
  AppLocalizations l10n,
  ContractRefusalReason? reason,
) {
  return switch (reason) {
    ContractRefusalReason.foundAnotherTransport =>
      l10n.contractClientFoundTransport,
    ContractRefusalReason.noLongerNeeded => l10n.contractClientNoLongerNeeds,
    ContractRefusalReason.disagreeWithTerms => l10n.contractClientDisagreed,
    ContractRefusalReason.wrongContractData => l10n.contractRefusedWrongData,
    _ => null,
  };
}

List<ContractAction> cancelledActionsOf(
  ContractCancelledCase cancelledCase, {
  required bool isClient,
}) {
  if (!isClient) {
    return const [ContractAction.seeNegotiations, ContractAction.talkToSupport];
  }
  return switch (cancelledCase) {
    ContractCancelledCase.otherRefused ||
    ContractCancelledCase.byVanep ||
    ContractCancelledCase.unknown => const [
      ContractAction.searchDriver,
      ContractAction.talkToSupport,
    ],
    ContractCancelledCase.youRefused || ContractCancelledCase.otherDeadline =>
      const [ContractAction.searchDriver, ContractAction.requestQuote],
    ContractCancelledCase.yourDeadline => const [
      ContractAction.requestQuote,
      ContractAction.searchDriver,
    ],
    ContractCancelledCase.slotTaken => const [
      ContractAction.seeVans,
      ContractAction.talkToSupport,
    ],
    ContractCancelledCase.contractedElsewhere => const [ContractAction.seeVans],
  };
}
