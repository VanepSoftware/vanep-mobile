import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';

enum AcceptRejectionAction { askAdjustment, openChat, openPersonalAddress }

class AcceptRejectionCopy {
  const AcceptRejectionCopy({
    required this.title,
    required this.message,
    required this.dismissLabel,
    required this.actionLabel,
    required this.action,
  });

  final String title;
  final String message;
  final String dismissLabel;
  final String actionLabel;
  final AcceptRejectionAction action;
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
  final validUntil = formatDayAndMonth(l10n, proposal.validUntil);
  return switch (rejection) {
    AcceptRejection.slotTaken => AcceptRejectionCopy(
      title: l10n.proposalRejectionSlotTakenTitle,
      message: proposal.items.length == 1
          ? l10n.proposalRejectionSlotTakenOne(names)
          : l10n.proposalRejectionSlotTakenMany,
      dismissLabel: l10n.proposalRejectionClose,
      actionLabel: l10n.proposalDetailAskAdjustment,
      action: AcceptRejectionAction.askAdjustment,
    ),
    AcceptRejection.stale => AcceptRejectionCopy(
      title: l10n.proposalRejectionStaleTitle,
      message: l10n.proposalRejectionStaleMessage(names),
      dismissLabel: l10n.proposalRejectionClose,
      actionLabel: l10n.proposalDetailAskAdjustment,
      action: AcceptRejectionAction.askAdjustment,
    ),
    AcceptRejection.expired => AcceptRejectionCopy(
      title: l10n.proposalRejectionExpiredTitle,
      message: l10n.proposalRejectionExpiredMessage(validUntil),
      dismissLabel: l10n.proposalRejectionClose,
      actionLabel: l10n.proposalRejectionOpenChat,
      action: AcceptRejectionAction.openChat,
    ),
    AcceptRejection.clientAddressRequired => AcceptRejectionCopy(
      title: l10n.proposalRejectionAddressTitle,
      message: l10n.proposalRejectionAddressMessage,
      dismissLabel: l10n.proposalRejectionNotNow,
      actionLabel: l10n.proposalRejectionRegister,
      action: AcceptRejectionAction.openPersonalAddress,
    ),
    AcceptRejection.driverPending => AcceptRejectionCopy(
      title: l10n.proposalRejectionDriverPendingTitle,
      message: l10n.proposalRejectionDriverPendingMessage(validUntil),
      dismissLabel: l10n.proposalRejectionClose,
      actionLabel: l10n.proposalRejectionOpenChat,
      action: AcceptRejectionAction.openChat,
    ),
    AcceptRejection.consentRequired => null,
  };
}
