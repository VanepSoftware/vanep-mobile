import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/proposal_detail_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';

class OtherProposalsSection extends StatelessWidget {
  const OtherProposalsSection({
    required this.requests,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final List<ClientServiceRequest> requests;
  final DateTime now;
  final ValueChanged<ClientServiceRequest> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProposalsSectionTitle(
          title: l10n.detailOtherProposals(requests.length),
        ),
        OtherProposalsCard(requests: requests, now: now, onOpen: onOpen),
      ],
    );
  }
}

class OtherProposalsCard extends StatelessWidget {
  const OtherProposalsCard({
    required this.requests,
    required this.now,
    required this.onOpen,
    super.key,
  });

  final List<ClientServiceRequest> requests;
  final DateTime now;
  final ValueChanged<ClientServiceRequest> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepMenuCard(
      items: [
        for (final request in requests)
          if (request.currentProposal case final proposal?)
            VanepMenuItem(
              leading: VanepPersonAvatar(name: request.driverName),
              label: request.driverName,
              subtitle: formatInstallments(
                l10n,
                proposal.installments,
                proposal.installmentAmountCents,
              ),
              detail: Text(
                formatDaysLeft(l10n, proposal.validUntil, now),
                style: context.typography.cardSubtitle.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => onOpen(request),
            ),
      ],
    );
  }
}
