import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/ui/vanep_card_deck.dart';
import 'package:vanep_mobile/core/ui/vanep_trip_line.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

class ContractFirstTripCard extends StatelessWidget {
  const ContractFirstTripCard({required this.trip, super.key});

  final ContractFirstTripView trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.card,
        border: Border.all(color: palette.cardBorder),
        borderRadius: BorderRadius.circular(vanepDeckCardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.contractFirstTrip,
                  style: context.typography.sectionTitle,
                ),
              ),
              if (trip.countdown case final countdown?)
                Text(
                  countdown,
                  style: context.typography.ratingLabel.copyWith(
                    color: palette.success,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                trip.day,
                style: context.typography.pageTitle.copyWith(
                  fontSize: 46,
                  height: 1.1,
                  letterSpacing: -1.5,
                ),
              ),
            ),
          ),
          Text(
            trip.caption,
            style: context.typography.fieldLabel.copyWith(
              fontSize: 16,
              color: palette.textSecondary,
            ),
          ),
          if (trip.route case final route?) ...[
            const SizedBox(height: 16),
            VanepTripLine(
              leg: route.leg,
              marks: (stops: const [], labels: labelsOf(route), edgeRoom: 1),
              tone: TripLineTone.plain(palette, label: palette.textPrimary),
            ),
          ],
        ],
      ),
    );
  }

  // The students are at the end where they get on, or off on the way back.
  List<TripLineLabel> labelsOf(ContractTripRouteView route) {
    final isOutbound = route.leg == RouteLeg.outbound;
    return [
      if (isOutbound) (at: 0, text: route.students),
      if (route.school case final school?)
        (at: isOutbound ? 1 : 0, text: school),
      if (!isOutbound) (at: 1, text: route.students),
    ];
  }
}
