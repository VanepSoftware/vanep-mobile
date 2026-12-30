import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_trip_card.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../../contracts/contracts_fixtures.dart';
import '../../fixtures/client_vans_fixture.dart';
import '../../support/client_vans_harness.dart';

void main() {
  Future<void> pumpTrip(WidgetTester tester, ClientVan van, DateTime now) {
    return tester.pumpWidget(
      clientVanCardApp(ClientVanTripCard(contract: van.contract!, now: now)),
    );
  }

  testWidgets('shows the time, the way and who is on the trip', (tester) async {
    await pumpTrip(tester, testClientVan, testVansNow);

    expect(find.text('Próxima viagem'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.text('6:40'), findsOneWidget);
    expect(find.text('Ida'), findsOneWidget);
    expect(find.text('Ana e Pedro'), findsOneWidget);
  });

  testWidgets('after the trip to school the next one is the way back', (
    tester,
  ) async {
    await pumpTrip(tester, testClientVan, DateTime(2026, 10, 7, 6, 41));

    expect(find.text('12:25'), findsOneWidget);
    expect(find.text('Volta'), findsOneWidget);
  });

  testWidgets('a van with a single student shows the school', (tester) async {
    await pumpTrip(
      tester,
      testVan(passengers: [testPassenger('Ana')]),
      testVansNow,
    );

    expect(find.text('Colégio Delta'), findsOneWidget);
    expect(find.text('Ana'), findsNothing);
  });

  testWidgets('only one of the students going shows the name', (tester) async {
    final van = testVan(
      passengers: [
        testPassenger('Ana'),
        testPassenger(
          'Pedro',
          slots: testSlots(weekdays: const [Weekday.monday]),
        ),
      ],
    );

    await pumpTrip(tester, van, testVansNow);

    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Colégio Delta'), findsNothing);
  });

  testWidgets('the last trip of the day over shows the one of tomorrow', (
    tester,
  ) async {
    await pumpTrip(tester, testClientVan, DateTime(2026, 10, 7, 20));

    expect(find.text('Amanhã'), findsOneWidget);
    expect(find.text('6:40'), findsOneWidget);
  });

  testWidgets('a day without trip says so and when the next one is', (
    tester,
  ) async {
    await pumpTrip(tester, testClientVan, DateTime(2026, 10, 10, 9));

    expect(find.text('Sem viagem hoje'), findsOneWidget);
    expect(find.text('Segunda, 6:40'), findsOneWidget);
    expect(find.text('Ida'), findsNothing);
  });

  testWidgets('the texts of a day without trip never touch the van', (
    tester,
  ) async {
    for (final (width, textScale) in [(322.0, 1.0), (252.0, 1.3)]) {
      await tester.pumpWidget(
        clientVanCardApp(
          width: width,
          textScale: textScale,
          ClientVanTripCard(
            contract: testClientVan.contract!,
            now: DateTime(2026, 10, 10, 9),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final van = tester.getRect(find.byType(VanepIllustration));
      for (final text in ['Sem viagem hoje', 'Segunda, 6:40']) {
        expect(
          tester.getRect(find.text(text)).right,
          lessThanOrEqualTo(van.left),
          reason: '$text at $width x $textScale',
        );
      }
    }
  });

  testWidgets('after the last trip of the contract nothing is promised', (
    tester,
  ) async {
    await pumpTrip(tester, testClientVan, DateTime(2026, 12, 17, 20));

    expect(find.text('Sem mais viagens'), findsOneWidget);
    expect(find.text('Próxima viagem'), findsNothing);
  });

  testWidgets('a signed contract shows the first trip of the year', (
    tester,
  ) async {
    final van = testVan(
      status: ContractStatus.signed,
      startsOn: DateTime(2027, 2),
      endsOn: DateTime(2027, 12, 17),
      passengers: [
        testPassenger(
          'Júlia',
          schoolName: 'Escola Aurora',
          slots: testSlots(outbound: const ClockTime(hour: 6, minute: 55)),
        ),
      ],
    );

    await tester.pumpWidget(
      clientVanCardApp(
        FirstVanTripCard(contract: van.contract!, now: testVansNow),
      ),
    );

    expect(find.text('Primeira viagem'), findsOneWidget);
    expect(find.text('Assinado'), findsOneWidget);
    expect(find.text('1º fev'), findsOneWidget);
    expect(find.text('Ida de Júlia, 6:55'), findsOneWidget);
    expect(find.text('Escola Aurora'), findsOneWidget);
  });

  testWidgets('a signed contract without schedule shows when it starts', (
    tester,
  ) async {
    final van = testVan(
      status: ContractStatus.signed,
      startsOn: DateTime(2027, 2),
      endsOn: DateTime(2027, 12, 17),
      passengers: [testPassenger('Júlia', slots: const [])],
    );

    await tester.pumpWidget(
      clientVanCardApp(
        FirstVanTripCard(contract: van.contract!, now: testVansNow),
      ),
    );

    expect(find.text('1º fev'), findsOneWidget);
    expect(find.text('Início do contrato'), findsOneWidget);
    expect(find.byIcon(Icons.school_rounded), findsNothing);
  });
}
