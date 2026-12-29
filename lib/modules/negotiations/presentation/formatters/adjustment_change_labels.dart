import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';

// The two sides of a day that changed: "Ida e volta" and "Só ida" when it only
// lost a leg, the times of the changed legs otherwise.
({String before, String after}) formatWeekdayChange(
  AppLocalizations l10n,
  WeekdayChange change,
) {
  final hasOnlyLostLegs = change.after.entries.every(
    (leg) => change.before[leg.key] == leg.value,
  );
  if (hasOnlyLostLegs) {
    return (
      before: formatRiddenLegs(l10n, change.before),
      after: formatRiddenLegs(l10n, change.after),
    );
  }
  final legs = change.changedLegs;
  return (
    before: formatTimesOfLegs(l10n, change.before, legs),
    after: formatTimesOfLegs(l10n, change.after, legs),
  );
}

String formatRiddenLegs(AppLocalizations l10n, Map<RouteLeg, ClockTime> times) {
  final hasOutbound = times.containsKey(RouteLeg.outbound);
  final hasHomebound = times.containsKey(RouteLeg.homebound);
  if (hasOutbound && hasHomebound) return l10n.adjustmentDayRoundTrip;
  if (hasOutbound) return l10n.adjustmentDayOutboundOnly;
  if (hasHomebound) return l10n.adjustmentDayHomeboundOnly;
  return l10n.adjustmentDayNotRidden;
}

String formatTimesOfLegs(
  AppLocalizations l10n,
  Map<RouteLeg, ClockTime> times,
  List<RouteLeg> legs,
) {
  final ridden = [
    for (final leg in legs)
      if (times[leg] case final time?)
        '${routeLegLabel(l10n, leg)} ${formatClockTime(time)}',
  ];
  if (ridden.isNotEmpty) return ridden.join('\n');
  return times.isEmpty
      ? l10n.adjustmentDayNotRidden
      : formatRiddenLegs(l10n, times);
}
