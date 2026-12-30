import 'package:flutter/widgets.dart';

import 'package:vanep_mobile/core/ui/vanep_notice_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/accept_rejection_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';

Future<AcceptRejectionAction?> showAcceptRejectionSheet(
  BuildContext context, {
  required AcceptRejection rejection,
  required Proposal proposal,
  required bool canChat,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final copy = acceptRejectionCopyOf(l10n, rejection, proposal);
  if (copy == null) return null;
  final offersChat = copy.offersChat && canChat;
  // True for the action, false for the link and null when dismissed.
  final choice = await showVanepSheet<bool>(
    context: context,
    builder: (_) => VanepNoticeSheet(
      illustration: copy.illustration,
      title: copy.title,
      text: copy.message,
      actionLabel: copy.actionLabel,
      actionIcon: copy.actionIcon,
      dismissLabel: offersChat
          ? l10n.clientProposalsChat
          : l10n.proposalRejectionNotNow,
    ),
  );
  return switch (choice) {
    true => copy.action,
    false when offersChat => AcceptRejectionAction.openChat,
    _ => null,
  };
}
