import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_schedule_table.dart';

import '../../../core/ui/localized_harness.dart';

void main() {
  Future<void> pumpTable(
    WidgetTester tester,
    List<ContractScheduleDay> days,
  ) async {
    await tester.pumpWidget(
      localizedHarness(Scaffold(body: ContractScheduleTable(days: days))),
    );
  }

  testWidgets('one row per day with a column per leg and a dash for a gap', (
    tester,
  ) async {
    await pumpTable(tester, const [
      ContractScheduleDay(day: 'Seg', outbound: '06:50', homebound: '12:30'),
      ContractScheduleDay(day: 'Ter', homebound: '18:00'),
      ContractScheduleDay(day: 'Qua', outbound: '07:15'),
    ]);

    expect(find.text('Dias e horários'), findsOneWidget);
    expect(find.text('Ida'), findsOneWidget);
    expect(find.text('Volta'), findsOneWidget);
    for (final text in ['Seg', 'Ter', 'Qua', '06:50', '12:30', '18:00']) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text('—'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Sem viagem'), findsNWidgets(2));
    expect(
      tester.getCenter(find.text('Ida')).dx,
      tester.getCenter(find.text('06:50')).dx,
    );
    expect(
      tester.getCenter(find.text('Volta')).dx,
      tester.getCenter(find.text('12:30')).dx,
    );
    expect(
      tester.getTopLeft(find.text('Seg')).dy,
      lessThan(tester.getTopLeft(find.text('Ter')).dy),
    );
  });

  testWidgets('a leg the student never rides has no column', (tester) async {
    await pumpTable(tester, const [
      ContractScheduleDay(day: 'Seg', homebound: '18:00'),
      ContractScheduleDay(day: 'Ter', homebound: '17:30'),
    ]);

    expect(find.text('Ida'), findsNothing);
    expect(find.text('Volta'), findsOneWidget);
    expect(find.text('—'), findsNothing);
  });

  testWidgets('the dash is muted, not as loud as a time', (tester) async {
    await pumpTable(tester, const [
      ContractScheduleDay(day: 'Seg', outbound: '06:50'),
      ContractScheduleDay(day: 'Ter', homebound: '18:00'),
    ]);

    final palette = tester.element(find.byType(ContractScheduleTable)).palette;
    final dash = tester.widget<Text>(find.text('—').first);
    expect(dash.style?.color, palette.textMuted);
  });
}
