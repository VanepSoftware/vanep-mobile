import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_leg_times_table.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';

String? contractScheduleTimeOn(ContractScheduleDay day, RouteLeg leg) {
  return switch (leg) {
    RouteLeg.outbound => day.outbound,
    RouteLeg.homebound => day.homebound,
  };
}

// A student's days and times on the same grid the driver filled them in: one
// row per day with a trip, a column per leg the student rides, a dash where
// the day has no trip on that leg.
class ContractScheduleTable extends StatelessWidget {
  const ContractScheduleTable({required this.days, super.key});

  final List<ContractScheduleDay> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final legs = [
      for (final leg in RouteLeg.values)
        if (days.any((day) => contractScheduleTimeOn(day, leg) != null)) leg,
    ];
    final headerStyle = context.typography.cardSubtitle.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w700,
    );
    final timeStyle = context.typography.cardSubtitle.copyWith(
      color: context.palette.textPrimary,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final gapStyle = context.typography.cardSubtitle.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.contractScheduleTitle, style: context.typography.fieldLabel),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VanepLegTimesRow(
                  leading: const SizedBox.shrink(),
                  cells: [
                    for (final leg in legs)
                      Text(
                        routeLegLabel(l10n, leg),
                        textAlign: TextAlign.center,
                        style: headerStyle,
                      ),
                  ],
                ),
                for (final day in days)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: VanepLegTimesRow(
                      leading: Text(
                        day.day,
                        style: context.typography.cardSubtitle,
                      ),
                      cells: [
                        for (final leg in legs)
                          if (contractScheduleTimeOn(day, leg) case final time?)
                            Text(
                              time,
                              textAlign: TextAlign.center,
                              style: timeStyle,
                            )
                          else
                            Semantics(
                              label: l10n.contractScheduleNoTrip,
                              excludeSemantics: true,
                              child: Text(
                                '—',
                                textAlign: TextAlign.center,
                                style: gapStyle,
                              ),
                            ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
