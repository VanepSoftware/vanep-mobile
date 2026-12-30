import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposals_building_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

class AwaitingSignatureCard extends StatelessWidget {
  const AwaitingSignatureCard({
    required this.request,
    required this.onOpenContract,
    super.key,
  });

  final ClientServiceRequest request;
  final VoidCallback onOpenContract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      onTap: onOpenContract,
      child: ProposalDriverHeader(
        request: request,
        subtitle: l10n.clientProposalsForChild(
          formatRequestChildren(l10n, request),
        ),
        trailing: Icon(Icons.chevron_right, color: context.palette.textMuted),
      ),
    );
  }
}
