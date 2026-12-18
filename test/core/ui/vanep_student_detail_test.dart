import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';

import 'localized_harness.dart';

const timedContent = VanepStudentDetailContent(
  name: 'Theo Andrade',
  seed: 'dep-theo',
  days: [
    VanepStudentDay(
      weekday: Weekday.monday,
      shiftLabel: 'Tarde',
      hasOutbound: true,
      outboundTime: ClockTime(hour: 11, minute: 50),
      homeboundTime: ClockTime(hour: 18, minute: 0),
    ),
    VanepStudentDay(
      weekday: Weekday.tuesday,
      shiftLabel: 'Tarde',
      hasOutbound: true,
      hasHomebound: true,
      outboundTime: ClockTime(hour: 13, minute: 0),
      homeboundTime: ClockTime(hour: 18, minute: 0),
    ),
  ],
);

const content = VanepStudentDetailContent(
  name: 'Theo Andrade',
  seed: 'dep-theo',
  ageLabel: '9 anos',
  school: VanepStudentPlace(
    title: 'Colégio Delta',
    details: 'QNL 22, Taguatinga/DF',
  ),
  pickup: VanepStudentPlace(title: 'Rua 8', details: 'Jardins · São Paulo/SP'),
  pickupRows: [
    VanepStudentInfo(label: 'Espera no ponto', values: ['até 5 min']),
  ],
  pickupNote: 'Nota do embarque',
  days: [
    VanepStudentDay(
      weekday: Weekday.monday,
      shiftLabel: 'Manhã',
      hasOutbound: true,
      hasHomebound: false,
    ),
  ],
  daysNote: 'Turnos do cadastro',
);

void main() {
  Future<void> pumpBody(
    WidgetTester tester, {
    VanepStudentDetailContent body = content,
    void Function(Weekday weekday, RouteLeg leg)? onLegToggled,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHarness(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: VanepStudentDetailBody(
              content: body,
              onLegToggled: onLegToggled,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the header, the school, the pickup and the days', (
    tester,
  ) async {
    await pumpBody(tester);

    expect(find.text('Theo Andrade'), findsOneWidget);
    expect(find.text('9 anos'), findsOneWidget);
    expect(find.text('Escola'), findsOneWidget);
    expect(find.text('Colégio Delta'), findsOneWidget);
    expect(find.text('QNL 22, Taguatinga/DF'), findsOneWidget);
    expect(find.text('Embarque'), findsOneWidget);
    expect(find.text('Rua 8'), findsOneWidget);
    expect(find.text('Espera no ponto'), findsOneWidget);
    expect(find.text('até 5 min'), findsOneWidget);
    expect(find.text('Nota do embarque'), findsOneWidget);
    expect(find.text('Dias e trechos'), findsOneWidget);
    expect(find.text('Turnos do cadastro'), findsOneWidget);
  });

  testWidgets('a chosen leg shows its time of the day, without the check', (
    tester,
  ) async {
    await pumpBody(tester, body: timedContent);

    expect(find.text('11:50'), findsOneWidget);
    expect(find.text('13:00'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.bySemanticsLabel('Segunda, Ida, 11:50'), findsOneWidget);
    expect(find.bySemanticsLabel('Segunda, sem volta'), findsOneWidget);
  });

  testWidgets('read only legs announce selection, not a toggle', (
    tester,
  ) async {
    await pumpBody(tester, body: timedContent);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Segunda, Ida, 11:50')),
      isSemantics(isSelected: true, hasToggledState: false),
    );
  });

  testWidgets('chips with times grow with large text', (tester) async {
    await pumpBody(tester, body: timedContent, textScale: 2);

    expect(tester.takeException(), isNull);
    expect(find.text('11:50'), findsOneWidget);
  });

  testWidgets('legs without times keep the check', (tester) async {
    await pumpBody(tester);

    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('every weekday gets a row; a day off shows only an icon', (
    tester,
  ) async {
    await pumpBody(tester);

    expect(find.byType(VanepStudentDayRow), findsNWidgets(7));
    expect(find.text('Manhã'), findsOneWidget);
    expect(find.byIcon(Icons.do_not_disturb_on_outlined), findsNWidgets(6));
    expect(find.text('Sem aula'), findsNothing);
  });

  testWidgets('read only legs show a dash in place of a leg not taken', (
    tester,
  ) async {
    await pumpBody(tester);

    final chips = tester.widgetList<VanepStudentLegChip>(
      find.byType(VanepStudentLegChip),
    );
    expect([for (final chip in chips) chip.isSelected], [true]);
    expect([for (final chip in chips) chip.onTap], [null]);
    expect(find.byType(VanepStudentNoLeg), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('editable legs report the day and the leg', (tester) async {
    final toggled = <(Weekday, RouteLeg)>[];
    await pumpBody(
      tester,
      onLegToggled: (weekday, leg) => toggled.add((weekday, leg)),
    );

    await tester.tap(find.byType(VanepStudentLegChip).last);

    expect(toggled, [(Weekday.monday, RouteLeg.homebound)]);
  });

  testWidgets('a student row without a tap has no chevron', (tester) async {
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepStudentsSection(
            title: 'Alunos',
            items: [
              studentMenuItem(name: 'Ana Souza', seed: 'dep-ana'),
              studentMenuItem(
                name: 'Pedro Souza',
                seed: 'dep-pedro',
                subtitle: '11 anos',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(VanepMenuCard), findsOneWidget);
    expect(find.text('11 anos'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });
}
