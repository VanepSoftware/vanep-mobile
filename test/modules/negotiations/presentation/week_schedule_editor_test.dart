import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_picker_pill.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_week.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/week_schedule_editor.dart';

import '../../../core/ui/localized_host.dart';
import '../negotiations_fixtures.dart';

const noon = ClockTime(hour: 12, minute: 5);
const six = ClockTime(hour: 18, minute: 0);

ProposalDraftItem weekWithTimes() {
  return ProposalDraftItem.fromRequestItem(
    TestDriverRequestItem(
      days: roundTripOn([Weekday.monday, Weekday.tuesday, Weekday.wednesday]),
    ),
  ).withMainTime(RouteLeg.outbound, noon).withMainTime(RouteLeg.homebound, six);
}

class EditorHost extends StatefulWidget {
  const EditorHost({required this.item, super.key});

  final ProposalDraftItem item;

  @override
  State<EditorHost> createState() => EditorHostState();
}

class EditorHostState extends State<EditorHost> {
  late ProposalDraftItem item = widget.item;

  @override
  Widget build(BuildContext context) {
    return WeekScheduleEditor(
      item: item,
      studentName: 'Pedro',
      onChanged: (updated) => setState(() => item = updated),
    );
  }
}

void main() {
  ProposalDraftItem itemOf(WidgetTester tester) =>
      tester.state<EditorHostState>(find.byType(EditorHost)).item;

  Finder chipOf(RouteLeg leg, Weekday weekday) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is LegWeekCard && widget.leg == leg,
    ),
    matching: find.byWidgetPredicate(
      (widget) => widget is WeekDayChip && widget.weekday == weekday,
    ),
  );

  testWidgets('without a time, the clock of the way back starts at noon', (
    tester,
  ) async {
    final item = ProposalDraftItem.fromRequestItem(
      TestDriverRequestItem(days: roundTripOn([Weekday.monday])),
    );
    await tester.pumpWidget(localizedHost(EditorHost(item: item)));

    await tester.tap(find.text('Definir').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(itemOf(tester).mainTimeOf(RouteLeg.homebound), firstHomeboundTime);
  });

  testWidgets('taking a day out and back keeps its time', (tester) async {
    await tester.pumpWidget(localizedHost(EditorHost(item: weekWithTimes())));

    await tester.tap(chipOf(RouteLeg.outbound, Weekday.tuesday));
    await tester.pump();
    expect(itemOf(tester).daysOf(RouteLeg.outbound), [
      Weekday.monday,
      Weekday.wednesday,
    ]);

    await tester.tap(chipOf(RouteLeg.outbound, Weekday.tuesday));
    await tester.pump();
    expect(itemOf(tester), weekWithTimes());
  });

  testWidgets('a day that was not requested cannot be chosen', (tester) async {
    await tester.pumpWidget(localizedHost(EditorHost(item: weekWithTimes())));

    await tester.tap(chipOf(RouteLeg.outbound, Weekday.friday));
    await tester.pump();

    expect(itemOf(tester), weekWithTimes());
  });

  testWidgets('sets another time for one day and removes it', (tester) async {
    final item = weekWithTimes().withDayTimes(Weekday.tuesday, {
      RouteLeg.homebound: const ClockTime(hour: 17, minute: 0),
    });
    await tester.pumpWidget(localizedHost(EditorHost(item: item)));

    expect(find.text('Terça'), findsOneWidget);
    expect(find.text('Volta às 17:00'), findsOneWidget);
    expect(find.text('Horário diferente em outro dia'), findsOneWidget);

    await tester.tap(find.byTooltip('Tirar o horário diferente'));
    await tester.pump();

    expect(itemOf(tester), weekWithTimes());
    expect(find.text('Horário diferente em um dia'), findsOneWidget);
  });

  testWidgets('the sheet saves only a time that changed', (tester) async {
    await tester.pumpWidget(localizedHost(EditorHost(item: weekWithTimes())));

    await tester.tap(find.text('Horário diferente em um dia'));
    await tester.pumpAndSettle();
    expect(find.text('Vale só para Pedro.'), findsOneWidget);

    final sheet = find.byType(DifferentDaySheet);
    await tester.tap(
      find.descendant(
        of: sheet,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is WeekDayChip && widget.weekday == Weekday.wednesday,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Salvar'));
    await tester.pump();
    expect(sheet, findsOneWidget);

    await tester.tap(
      find.descendant(of: sheet, matching: find.byType(VanepPickerPill)).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(
      find
          .descendant(
            of: find.byType(TimePickerDialog),
            matching: find.byType(TextField),
          )
          .first,
      '17',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Nos outros dias, 18:00'), findsOneWidget);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(itemOf(tester).differentTimesOn(Weekday.wednesday), {
      RouteLeg.homebound: const ClockTime(hour: 17, minute: 0),
    });
  });
}
