import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_trip.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';

import '../../fixtures/client_vans_fixture.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  VanTrip tripWith(RouteLeg leg, List<(String, List<String>)> stops) {
    return VanTrip(
      day: testVansNow,
      leg: leg,
      time: const ClockTime(hour: 6, minute: 40),
      stops: [
        for (final (school, names) in stops)
          VanTripStop(schoolName: school, dependentNames: names),
      ],
    );
  }

  group('names', () {
    test('a van is called by the first name of the driver', () {
      expect(clientVanTitle(l10n, testClientVan), 'Van de Carlos');
      expect(clientVanPassengerNames(l10n, testClientVan), 'Ana e Pedro');
    });

    test('up to three names are together and the others are counted', () {
      expect(tripNamesTogether(l10n, ['Ana Souza']), 'Ana');
      expect(
        tripNamesTogether(l10n, ['Ana Souza', 'Bia Souza', 'Pedro Souza']),
        'Ana, Bia e Pedro',
      );
      expect(
        tripNamesTogether(l10n, ['Ana', 'Bia', 'Pedro', 'Caio', 'Duda']),
        'Ana e mais 4',
      );
    });
  });

  test('only what the family solves is shown as pending', () {
    final labels = {
      for (final stage in ClientVanStage.values)
        stage: ?clientVanPendingLabel(l10n, stage),
    };

    expect(labels, {
      ClientVanStage.yourSignature: 'Falta assinar',
      ClientVanStage.emailProblem: 'Confira o e-mail',
    });
  });

  test('a day is said by name while it is in the next week', () {
    final now = DateTime(2026, 10, 7, 23, 50);

    expect(tripDayLabel(l10n, DateTime(2026, 10, 7), now), 'Hoje');
    expect(tripDayLabel(l10n, DateTime(2026, 10, 8), now), 'Amanhã');
    expect(tripDayLabel(l10n, DateTime(2026, 10, 12), now), 'Segunda');
    expect(tripDayLabel(l10n, DateTime(2026, 10, 14), now), '14 out');
  });

  test('the first trip says the way, who goes and the time', () {
    final trip = tripWith(RouteLeg.outbound, [
      ('Colégio Delta', ['Ana Souza', 'Pedro Souza']),
    ]);

    expect(firstTripDescription(l10n, trip), 'Ida de Ana e Pedro, 6:40');
  });

  group('trip line', () {
    test('one stop is at the school end of the line', () {
      const stops = [
        ('Colégio Delta', ['Ana Souza']),
      ];

      expect(
        tripLineMarksOf(
          l10n,
          tripWith(RouteLeg.outbound, stops),
          showsSchool: true,
        ).labels,
        [(at: 1.0, text: 'Colégio Delta')],
      );
      expect(
        tripLineMarksOf(
          l10n,
          tripWith(RouteLeg.homebound, stops),
          showsSchool: false,
        ).labels,
        [(at: 0.0, text: 'Ana')],
      );
    });

    test('only the name of a school has its room limited', () {
      final trip = tripWith(RouteLeg.outbound, [
        ('Colégio Delta', ['Ana Souza']),
      ]);

      expect(
        tripLineMarksOf(l10n, trip, showsSchool: true).edgeRoom,
        schoolNameRoom,
      );
      expect(tripLineMarksOf(l10n, trip, showsSchool: false).edgeRoom, 1);
    });

    test('on the way to school the last stop ends the line', () {
      final marks = tripLineMarksOf(
        l10n,
        tripWith(RouteLeg.outbound, [
          ('Colégio Delta', ['Ana Souza']),
          ('Escola Aurora', ['Pedro Souza']),
        ]),
        showsSchool: false,
      );

      expect(marks.stops, [0.5]);
      expect(marks.labels, [(at: 0.5, text: 'Ana'), (at: 1.0, text: 'Pedro')]);
    });

    test('on the way back the first stop starts the line', () {
      final marks = tripLineMarksOf(
        l10n,
        tripWith(RouteLeg.homebound, [
          ('Colégio Delta', ['Ana Souza']),
          ('Escola Aurora', ['Bia Souza']),
          ('Escola Horizonte', ['Pedro Souza']),
        ]),
        showsSchool: false,
      );

      expect(marks.stops, [0.36, 0.7]);
      expect(
        [for (final label in marks.labels) label.text],
        ['Ana', 'Bia', 'Pedro'],
      );
    });

    test('more stops than names fit are counted', () {
      final stops = [
        for (final name in ['Ana', 'Bia', 'Caio', 'Duda', 'Edu', 'Pedro'])
          ('Escola $name', [name]),
      ];
      final outbound = tripLineMarksOf(
        l10n,
        tripWith(RouteLeg.outbound, stops),
        showsSchool: false,
      );
      final homebound = tripLineMarksOf(
        l10n,
        tripWith(RouteLeg.homebound, stops),
        showsSchool: false,
      );

      expect(outbound.stops, hasLength(maxDrawnMiddleStops));
      expect(
        [for (final label in outbound.labels) label.text],
        ['5 paradas', 'Pedro'],
      );
      expect(
        [for (final label in homebound.labels) label.text],
        ['Ana', 'mais 5 paradas'],
      );
    });
  });
}
