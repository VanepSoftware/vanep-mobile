import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/adjustment_change_labels.dart';

void main() {
  late AppLocalizations l10n;
  const noon = ClockTime(hour: 12, minute: 10);
  const earlier = ClockTime(hour: 11, minute: 40);
  const evening = ClockTime(hour: 18, minute: 15);

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  ({String before, String after}) describe(
    Map<RouteLeg, ClockTime> before,
    Map<RouteLeg, ClockTime> after,
  ) => formatWeekdayChange(
    l10n,
    WeekdayChange(weekday: Weekday.wednesday, before: before, after: after),
  );

  test('a day that lost a leg says what is still ridden', () {
    expect(
      describe(
        {RouteLeg.outbound: noon, RouteLeg.homebound: evening},
        {RouteLeg.outbound: noon},
      ),
      (before: 'Ida e volta', after: 'Só ida'),
    );
  });

  test('a day taken out is not ridden', () {
    expect(
      describe({RouteLeg.outbound: noon, RouteLeg.homebound: evening}, {}),
      (before: 'Ida e volta', after: l10n.adjustmentDayNotRidden),
    );
  });

  test('another time shows only the leg that changed', () {
    expect(
      describe(
        {RouteLeg.outbound: noon, RouteLeg.homebound: evening},
        {RouteLeg.outbound: earlier, RouteLeg.homebound: evening},
      ),
      (before: 'Ida 12:10', after: 'Ida 11:40'),
    );
  });

  test('a day put in shows its times', () {
    expect(describe({}, {RouteLeg.outbound: noon}), (
      before: l10n.adjustmentDayNotRidden,
      after: 'Ida 12:10',
    ));
  });
}
