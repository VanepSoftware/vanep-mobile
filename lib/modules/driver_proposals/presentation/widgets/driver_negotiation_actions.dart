import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

typedef DriverRequestCallback = Future<void> Function(
  DriverServiceRequest request,
);

class DriverNegotiationActions {
  const DriverNegotiationActions({
    required this.onChat,
    required this.onDecline,
    required this.onComposeProposal,
    required this.onOpenContract,
    required this.onKeepCurrent,
    required this.onOpenNegotiations,
  });

  final DriverRequestCallback onChat;
  final Future<RequestDeclineOutcome?> Function(DriverServiceRequest request)
  onDecline;
  final Future<ProposalComposerOutcome?> Function(
    DriverServiceRequest request,
    Proposal? previousVersion,
  )
  onComposeProposal;
  final ValueChanged<String> onOpenContract;
  final Future<Proposal?> Function(
    DriverServiceRequest request,
    Proposal proposal,
  )
  onKeepCurrent;
  // Back to the negotiations tab, from wherever the request was opened.
  final VoidCallback onOpenNegotiations;

  VoidCallback? chatWith(DriverServiceRequest request) {
    if (request.conversationToken == null) return null;
    return () => onChat(request);
  }
}

Future<void> declineAndLeave(
  BuildContext context, {
  required DriverNegotiationActions actions,
  required DriverServiceRequest request,
  required Future<void> Function() reload,
}) async {
  final navigator = Navigator.of(context);
  switch (await actions.onDecline(request)) {
    case RequestDeclineOutcome.declined:
      navigator.pop(true);
    case RequestDeclineOutcome.outdated:
      await reload();
    case null:
      return;
  }
}

Future<void> composeAndLeave(
  BuildContext context, {
  required DriverNegotiationActions actions,
  required DriverServiceRequest request,
  required Future<void> Function() reload,
  Proposal? previousVersion,
}) async {
  final navigator = Navigator.of(context);
  switch (await actions.onComposeProposal(request, previousVersion)) {
    case ProposalComposerOutcome.sent:
      navigator.pop(true);
    case ProposalComposerOutcome.outdated:
      await reload();
    case null:
      return;
  }
}
