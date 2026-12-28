import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

typedef OpenNegotiationCallback = Future<void> Function(String requestToken);

// Where the driver solves what a proposal needs.
class DriverRequirementActions {
  const DriverRequirementActions({
    required this.onRegisterVan,
    required this.onOpenPersonalAddress,
    required this.onOpenDocuments,
    required this.onOpenPersonalDocuments,
    required this.onOpenVanDocuments,
  });

  final Future<void> Function() onRegisterVan;
  final Future<void> Function() onOpenPersonalAddress;
  final Future<void> Function() onOpenDocuments;
  final Future<void> Function() onOpenPersonalDocuments;
  final Future<void> Function(DriverVan van) onOpenVanDocuments;
}

class DriverNegotiationActions {
  const DriverNegotiationActions({
    required this.onChat,
    required this.onDecline,
    required this.onComposeProposal,
    required this.onKeep,
    required this.onOpenContract,
    required this.onOpenNegotiation,
    required this.onOpenNegotiations,
    required this.requirements,
  });

  final Future<void> Function(DriverServiceRequest request) onChat;

  final Future<RequestDeclineOutcome?> Function(DriverServiceRequest request)
  onDecline;

  final Future<ProposalComposerOutcome?> Function(
    ProposalComposerArguments arguments,
  )
  onComposeProposal;

  final Future<Proposal?> Function(
    DriverServiceRequest request,
    Proposal proposal,
    String keepLabel,
  )
  onKeep;

  final ValueChanged<String> onOpenContract;

  final OpenNegotiationCallback onOpenNegotiation;

  // Back to the negotiations tab, from wherever the request was opened.
  final VoidCallback onOpenNegotiations;

  final DriverRequirementActions requirements;

  Future<void> Function()? chatWith(DriverServiceRequest request) {
    if (request.conversationToken == null) return null;
    return () => onChat(request);
  }
}
