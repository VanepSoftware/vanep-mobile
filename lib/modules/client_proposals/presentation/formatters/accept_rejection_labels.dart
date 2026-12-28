import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';

enum AcceptRejectionAction {
  askAdjustment,
  searchDriver,
  openChat,
  openPersonalAddress,
}

class AcceptRejectionCopy {
  const AcceptRejectionCopy({
    required this.illustration,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.actionIcon,
    required this.action,
    this.offersChat = false,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String message;
  final String actionLabel;
  final IconData actionIcon;
  final AcceptRejectionAction action;

  // Offers the chat in the place of closing the notice.
  final bool offersChat;
}

String proposalChildrenNames(AppLocalizations l10n, Proposal proposal) {
  return joinNames(l10n, [
    for (final item in proposal.items) item.dependentFirstName,
  ]);
}

AcceptRejectionCopy? acceptRejectionCopyOf(
  AppLocalizations l10n,
  AcceptRejection rejection,
  Proposal proposal,
) {
  final names = proposalChildrenNames(l10n, proposal);
  return switch (rejection) {
    AcceptRejection.slotTaken => AcceptRejectionCopy(
      illustration: VanepIllustrationAsset.scheduleTaken,
      title: l10n.proposalRejectionSlotTakenTitle,
      message: proposal.items.length == 1
          ? l10n.proposalRejectionSlotTakenOne(names)
          : l10n.proposalRejectionSlotTakenMany,
      actionLabel: l10n.proposalDetailAskAdjustment,
      actionIcon: Icons.tune,
      action: AcceptRejectionAction.askAdjustment,
    ),
    AcceptRejection.stale => AcceptRejectionCopy(
      illustration: VanepIllustrationAsset.proposalChanged,
      title: l10n.proposalRejectionStaleTitle,
      message: l10n.proposalRejectionStaleMessage(names),
      actionLabel: l10n.proposalRejectionAskNewVersion,
      actionIcon: Icons.replay,
      action: AcceptRejectionAction.askAdjustment,
    ),
    AcceptRejection.expired => AcceptRejectionCopy(
      illustration: VanepIllustrationAsset.proposalExpired,
      title: l10n.proposalExpiredTitle,
      message: l10n.proposalExpiredDriverCanSend(
        formatDayAndMonth(l10n, proposal.validUntil),
      ),
      actionLabel: l10n.detailSearchOtherDriver,
      actionIcon: Icons.search,
      action: AcceptRejectionAction.searchDriver,
      offersChat: true,
    ),
    AcceptRejection.clientAddressRequired => AcceptRejectionCopy(
      illustration: VanepIllustrationAsset.addressMissing,
      title: l10n.proposalRejectionAddressTitle,
      message: l10n.proposalRejectionAddressMessage,
      actionLabel: l10n.proposalRejectionCompleteAddress,
      actionIcon: Icons.edit_location_alt_outlined,
      action: AcceptRejectionAction.openPersonalAddress,
    ),
    AcceptRejection.driverPending => AcceptRejectionCopy(
      illustration: VanepIllustrationAsset.driverUnderReview,
      title: l10n.proposalRejectionDriverPendingTitle,
      message: l10n.proposalRejectionDriverPendingMessage,
      actionLabel: l10n.clientProposalsChat,
      actionIcon: Icons.chat_bubble_outline,
      action: AcceptRejectionAction.openChat,
    ),
    AcceptRejection.consentRequired => null,
  };
}
