import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposals_building_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

(Color, Color) outcomeChipColors(VanepPalette palette, ClientTurn outcome) {
  return switch (outcome) {
    ClientTurn.accepted => (palette.avatarGreenSurface, palette.success),
    ClientTurn.awaitingSignature ||
    ClientTurn.expired => (palette.warningSurface, palette.warning),
    _ => (palette.surface, palette.textSecondary),
  };
}

class ClosedProposalCard extends StatelessWidget {
  const ClosedProposalCard({required this.request, this.onTap, super.key});

  final ClientServiceRequest request;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      onTap: onTap,
      child: ProposalDriverHeader(
        request: request,
        subtitle: l10n.clientProposalsForChild(
          formatRequestChildren(l10n, request),
        ),
        trailing: ProposalOutcomeChip(outcome: clientTurnOf(request)),
      ),
    );
  }
}

class ProposalOutcomeChip extends StatelessWidget {
  const ProposalOutcomeChip({required this.outcome, super.key});

  final ClientTurn outcome;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = outcomeChipColors(
      context.palette,
      outcome,
    );
    return VanepChip(
      label: clientTurnLabel(AppLocalizations.of(context)!, outcome),
      background: background,
      foreground: foreground,
    );
  }
}
