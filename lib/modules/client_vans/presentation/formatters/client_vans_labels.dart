import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_trip.dart';

const maxTripNamesTogether = 3;

String clientVanTitle(AppLocalizations l10n, ClientVan van) =>
    l10n.clientVansVanSelectorTitle(firstNameOf(van.driver.name));

String clientVanPassengerNames(AppLocalizations l10n, ClientVan van) {
  return joinFirstNames(l10n, [
    for (final item in van.passengers) item.dependentName,
  ]);
}

String? clientVanPendingLabel(AppLocalizations l10n, ClientVanStage stage) {
  return switch (stage) {
    ClientVanStage.yourSignature => l10n.clientVansNeedsSignature,
    ClientVanStage.emailProblem => l10n.clientVansNeedsEmail,
    _ => null,
  };
}

String tripDayLabel(AppLocalizations l10n, DateTime day, DateTime now) {
  return switch (calendarDaysBetween(now, day)) {
    0 => l10n.clientVanTripToday,
    1 => l10n.clientVanTripTomorrow,
    > 1 && < DateTime.daysPerWeek => weekdayLabel(
      l10n,
      Weekday.values[day.weekday - 1],
    ),
    _ => formatDayAndShortMonth(l10n, day),
  };
}

String tripNamesTogether(AppLocalizations l10n, List<String> names) {
  if (names.length <= maxTripNamesTogether) return joinFirstNames(l10n, names);
  return l10n.clientVanTripNamesAndMore(
    firstNameOf(names.first),
    names.length - 1,
  );
}

String firstTripDescription(AppLocalizations l10n, VanTrip trip) {
  return l10n.clientVanFirstTripOf(
    routeLegLabel(l10n, trip.leg),
    tripNamesTogether(l10n, trip.dependentNames),
    formatShortClockTime(trip.time),
  );
}

typedef TripLineLabel = ({double at, String text});

// The room is how much of the line the label at its end may take.
typedef TripLineMarks = ({
  List<double> stops,
  List<TripLineLabel> labels,
  double edgeRoom,
});

// School names can be very long and only need to be recognized.
const schoolNameRoom = 0.45;

const maxNamedMiddleStops = 2;

const maxDrawnMiddleStops = 4;

const crowdedStopsStart = 0.38;

const crowdedStopsEnd = 0.83;

// Along the line, from 0 where the van is to 1 where the trip ends. On the way
// to school the line starts at home; on the way back it ends there.
TripLineMarks tripLineMarksOf(
  AppLocalizations l10n,
  VanTrip trip, {
  required bool showsSchool,
}) {
  final texts = [
    for (final stop in trip.stops)
      showsSchool
          ? stop.schoolName
          : tripNamesTogether(l10n, stop.dependentNames),
  ];
  final startsAtSchool = trip.leg == RouteLeg.homebound;
  final edge = startsAtSchool
      ? (at: 0.0, text: texts.first)
      : (at: 1.0, text: texts.last);
  final middleTexts = startsAtSchool
      ? texts.sublist(1)
      : texts.sublist(0, texts.length - 1);
  final stops = middleStopPositions(middleTexts.length);
  final middle = middleTexts.length <= maxNamedMiddleStops
      ? [
          for (final (index, text) in middleTexts.indexed)
            (at: stops[index], text: text),
        ]
      : [
          (
            at: (crowdedStopsStart + crowdedStopsEnd) / 2,
            text: startsAtSchool
                ? l10n.clientVanTripMoreStops(middleTexts.length)
                : l10n.clientVanTripStops(middleTexts.length),
          ),
        ];
  return (
    stops: stops,
    labels: startsAtSchool ? [edge, ...middle] : [...middle, edge],
    edgeRoom: showsSchool ? schoolNameRoom : 1,
  );
}

List<double> middleStopPositions(int count) {
  if (count == 0) return const [];
  if (count == 1) return const [0.5];
  if (count == maxNamedMiddleStops) return const [0.36, 0.7];
  final drawn = count.clamp(0, maxDrawnMiddleStops);
  final step = (crowdedStopsEnd - crowdedStopsStart) / (drawn - 1);
  return [
    for (var index = 0; index < drawn; index++)
      crowdedStopsStart + step * index,
  ];
}
