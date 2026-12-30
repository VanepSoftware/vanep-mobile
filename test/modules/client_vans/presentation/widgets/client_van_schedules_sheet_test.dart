import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_schedules_sheet.dart';

import '../../../contracts/contracts_fixtures.dart';
import '../../support/client_vans_harness.dart';

void main() {
  testWidgets('shows each student with the times and the days of each way', (
    tester,
  ) async {
    useTestScreen(tester);
    await tester.pumpWidget(
      clientVansApp(
        Scaffold(
          body: ClientVanSchedulesSheet(
            passengers: [
              testPassenger('Ana'),
              testPassenger(
                'Pedro',
                schoolName: 'Escola Aurora',
                slots: [
                  ...testSlots(
                    weekdays: const [Weekday.monday, Weekday.wednesday],
                    outbound: const ClockTime(hour: 7, minute: 10),
                    homebound: null,
                  ),
                  ...testSlots(
                    weekdays: const [Weekday.friday],
                    outbound: const ClockTime(hour: 6, minute: 50),
                    homebound: null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Horários'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Colégio Delta'), findsOneWidget);
    expect(find.text('6:40'), findsOneWidget);
    expect(find.text('12:25'), findsOneWidget);
    expect(find.text('Escola Aurora'), findsOneWidget);
    expect(find.text('7:10'), findsOneWidget);
    expect(find.text('6:50'), findsOneWidget);
    expect(find.text('Volta'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('6:50')).dy,
      lessThan(tester.getTopLeft(find.text('7:10')).dy),
    );
  });
}
