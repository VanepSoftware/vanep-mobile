import 'package:flutter/widgets.dart';

import 'package:vanep_mobile/core/ui/vanep_confirm_dialog.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

Future<bool> confirmProposalDecline(
  BuildContext context,
  ClientServiceRequest request,
) {
  final l10n = AppLocalizations.of(context)!;
  return showVanepConfirmDialog(
    context: context,
    title: l10n.proposalDeclineConfirmTitle,
    message: l10n.proposalDeclineConfirmMessage(request.driverName),
    confirmLabel: l10n.proposalDetailDecline,
    cancelLabel: l10n.proposalConfirmBack,
    isDestructive: true,
  );
}
