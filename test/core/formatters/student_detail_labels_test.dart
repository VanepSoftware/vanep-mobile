import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

import '../../modules/negotiations/negotiations_fixtures.dart';
import '../domain/postal_address_fixture.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  test('the age label is empty without an age', () {
    expect(studentAgeLabel(l10n, 9), '9 anos');
    expect(studentAgeLabel(l10n, null), isNull);
  });

  test('the school shows the street and the city', () {
    expect(
      schoolPlaceOf('Colégio Delta', const TestPostalAddress()),
      const VanepStudentPlace(
        title: 'Colégio Delta',
        details: 'QNL 22, Taguatinga/DF',
      ),
    );
    expect(
      schoolPlaceOf('Colégio Delta', null),
      const VanepStudentPlace(title: 'Colégio Delta'),
    );
  });

  test('the full pickup shows the street, then neighborhood and city', () {
    expect(
      fullPickupPlaceOf(const TestPostalAddress()),
      const VanepStudentPlace(
        title: 'QNL 22',
        details: 'Taguatinga Norte · Taguatinga/DF',
      ),
    );
  });

  test('the area pickup falls back to the city', () {
    expect(
      areaPickupPlaceOf(
        neighborhood: 'Jardins',
        cityName: 'São Paulo',
        stateUf: 'SP',
      ),
      const VanepStudentPlace(title: 'Jardins', details: 'São Paulo/SP'),
    );
    expect(
      areaPickupPlaceOf(neighborhood: ' ', cityName: 'São Paulo'),
      const VanepStudentPlace(title: 'São Paulo'),
    );
    expect(areaPickupPlaceOf(), isNull);
  });

  test('each day joins its shifts in the order of the day', () {
    final days = studentDaysOfSlots(l10n, [
      ...roundTripSlotsOn([Weekday.monday]),
      const TestScheduleSlot(
        weekday: Weekday.monday,
        leg: RouteLeg.outbound,
        shift: OperationShift.morning,
      ),
      const TestScheduleSlot(
        weekday: Weekday.wednesday,
        leg: RouteLeg.outbound,
      ),
    ]);

    expect(days.map((day) => day.weekday), [Weekday.monday, Weekday.wednesday]);
    expect(days.first.shiftLabel, 'Manhã · Tarde');
    expect(days.last.hasOutbound, isTrue);
    expect(days.last.hasHomebound, isFalse);
  });

  test('each day carries its own time per leg', () {
    final days = studentDaysOfSlots(l10n, [
      ...roundTripSlotsOn([Weekday.monday]),
      const TestScheduleSlot(
        weekday: Weekday.tuesday,
        leg: RouteLeg.outbound,
        pickupTime: ClockTime(hour: 13, minute: 0),
      ),
    ]);

    expect(days.first.outboundTime, const ClockTime(hour: 12, minute: 5));
    expect(days.first.homeboundTime, const ClockTime(hour: 18, minute: 0));
    expect(days.last.outboundTime, const ClockTime(hour: 13, minute: 0));
    expect(days.last.homeboundTime, isNull);
  });

  test('two slots of the same leg on a day show the earliest time', () {
    expect(
      earliestPickupOf([
        const TestScheduleSlot(
          weekday: Weekday.monday,
          leg: RouteLeg.outbound,
          shift: OperationShift.afternoon,
        ),
        const TestScheduleSlot(
          weekday: Weekday.monday,
          leg: RouteLeg.outbound,
          shift: OperationShift.morning,
          pickupTime: ClockTime(hour: 6, minute: 40),
        ),
      ], RouteLeg.outbound),
      const ClockTime(hour: 6, minute: 40),
    );
    expect(
      earliestPickupOf(roundTripSlotsOn([Weekday.monday]), RouteLeg.outbound),
      const ClockTime(hour: 12, minute: 5),
    );
  });

  test('the wait at the stop is one row, and none without a wait', () {
    expect(waitAtStopRows(l10n, 10), const [
      VanepStudentInfo(label: 'Espera no ponto', values: ['até 10 min']),
    ]);
    expect(waitAtStopRows(l10n, null), isEmpty);
  });
}
