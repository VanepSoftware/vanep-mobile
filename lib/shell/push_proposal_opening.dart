import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

typedef OpenPushChat = Future<void> Function(
  BuildContext context,
  ChatPushTarget target,
  bool Function() isReplaced,
);

typedef FindPushProposal =
    Future<Result<NegotiationFailure, Proposal>> Function(String proposalToken);

/// A proposal link only names the proposal: the negotiation opens by the
/// request it belongs to. The answer is dropped when [isReplaced] by a later
/// target or when the shell is gone.
Future<void> openNegotiationOfProposal(
  BuildContext context,
  String proposalToken, {
  required FindPushProposal findProposal,
  required Future<void> Function(BuildContext context, String requestToken)
  openNegotiation,
  required bool Function() isReplaced,
}) async {
  final result = await findProposal(proposalToken);
  if (!context.mounted || isReplaced()) return;
  switch (result) {
    case Ok(:final value):
      await openNegotiation(context, value.serviceRequestToken);
    case Err(:final error):
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(AppLocalizations.of(context)!, error),
      );
  }
}
