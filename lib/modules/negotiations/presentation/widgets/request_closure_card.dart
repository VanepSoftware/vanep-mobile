import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

const requestClosureMarkSize = 44.0;

IconData requestClosureIcon(RequestClosure closure) {
  return switch (closure) {
    RequestClosure.contractedElsewhere => Icons.handshake_outlined,
    RequestClosure.cancelledByFamily => Icons.cancel_outlined,
  };
}

// The header of a withdrawn request: how it ended, without naming the driver
// the family signed with.
class RequestClosureCard extends StatelessWidget {
  const RequestClosureCard({
    required this.closure,
    required this.isDriver,
    super.key,
  });

  final RequestClosure closure;
  final bool isDriver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final typography = context.typography;
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              requestClosureTitle(l10n, closure).toUpperCase(),
              style: typography.overline.copyWith(color: palette.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: requestClosureMarkSize,
                  height: requestClosureMarkSize,
                  decoration: BoxDecoration(
                    color: palette.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: Icon(
                    requestClosureIcon(closure),
                    size: 22,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  requestClosureReason(l10n, closure, isDriver: isDriver),
                  style: typography.cardTitle.copyWith(fontSize: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
