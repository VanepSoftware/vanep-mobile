import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';

class DriverClosedRequestCard extends StatelessWidget {
  const DriverClosedRequestCard({
    required this.request,
    required this.closure,
    required this.onTap,
    super.key,
  });

  final DriverServiceRequest request;
  final RequestClosure closure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (reason, outcome) = switch (closure) {
      RequestClosure.contractedElsewhere => (
        l10n.driverClosedContractedElsewhere,
        l10n.driverClosedOutcome,
      ),
      RequestClosure.cancelledByFamily => (
        l10n.requestCancelledReason,
        l10n.driverCancelledOutcome,
      ),
    };
    return VanepCard(
      onTap: onTap,
      child: ProposalPersonHeader(
        avatar: VanepPersonAvatar(name: request.clientFirstName),
        name: formatClientAndChildren(l10n, request),
        subtitle: reason,
        trailing: ProposalStatusText(text: outcome),
      ),
    );
  }
}

class DriverClosedRequestFooter extends StatelessWidget {
  const DriverClosedRequestFooter({
    required this.onOpenNegotiations,
    super.key,
  });

  final VoidCallback onOpenNegotiations;

  @override
  Widget build(BuildContext context) {
    return VanepBottomBar(
      child: VanepSecondaryButton(
        label: AppLocalizations.of(context)!.driverSeeNegotiations,
        icon: Icons.handshake_outlined,
        onPressed: onOpenNegotiations,
      ),
    );
  }
}
