import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';

class ClientVanSelector extends StatelessWidget {
  const ClientVanSelector({
    required this.van,
    required this.anotherVanNeedsYou,
    required this.onTap,
    super.key,
  });

  final ClientVan van;
  final bool anotherVanNeedsYou;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      container: true,
      button: true,
      label: [
        l10n.clientVansSwitchVan(clientVanTitle(l10n, van)),
        if (anotherVanNeedsYou) l10n.clientVansAnotherVanNeedsYou,
      ].join(' '),
      onTap: onTap,
      excludeSemantics: true,
      child: VanepCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(
          children: [
            const VanepIconBadge(icon: Icons.airport_shuttle, size: 44),
            const SizedBox(width: 12),
            Expanded(child: ClientVanNames(van: van, titleSize: 17)),
            const SizedBox(width: 12),
            ClientVanSwitchIcon(showsPending: anotherVanNeedsYou),
          ],
        ),
      ),
    );
  }
}

class ClientVanNames extends StatelessWidget {
  const ClientVanNames({required this.van, this.titleSize = 16, super.key});

  final ClientVan van;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final passengers = clientVanPassengerNames(l10n, van);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          clientVanTitle(l10n, van),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.typography.cardTitle.copyWith(fontSize: titleSize),
        ),
        if (passengers.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            passengers,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.typography.cardSubtitle,
          ),
        ],
      ],
    );
  }
}

class ClientVanSwitchIcon extends StatelessWidget {
  const ClientVanSwitchIcon({required this.showsPending, super.key});

  final bool showsPending;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: context.palette.actionSurface,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.unfold_more_rounded, color: context.palette.action),
        ),
        if (showsPending)
          Positioned(
            top: -1,
            right: -1,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: context.palette.warning,
                shape: BoxShape.circle,
                border: Border.all(color: context.palette.card, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}
