import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';

import 'localized_host.dart';

void main() {
  Color borderOf(WidgetTester tester, int index) {
    final dot = tester.widget<Container>(
      find.descendant(
        of: find.byType(VanepTimelineDot).at(index),
        matching: find.byType(Container),
      ),
    );
    return ((dot.decoration! as BoxDecoration).border! as Border).top.color;
  }

  testWidgets('shows each step with its line of support and its date', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepTimeline(
          entries: [
            VanepTimelineEntry(
              label: 'Proposta aceita',
              date: '01/12',
              state: VanepTimelineState.done,
            ),
            VanepTimelineEntry(
              label: 'Você assina',
              detail: 'Em até 48 horas',
              state: VanepTimelineState.current,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Em até 48 horas'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('01/12')).dx,
      greaterThan(tester.getTopRight(find.text('Proposta aceita')).dx),
    );
  });

  testWidgets('a line joins the dots and stops at the last one', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepTimeline(
          entries: [
            VanepTimelineEntry(label: 'A', state: VanepTimelineState.done),
            VanepTimelineEntry(label: 'B', state: VanepTimelineState.current),
            VanepTimelineEntry(label: 'C'),
          ],
        ),
      ),
    );

    final lines = find.byKey(const ValueKey('vanep-timeline-line'));
    expect(lines, findsNWidgets(2));
    expect(
      tester.getBottomLeft(lines.first).dy,
      tester.getTopLeft(find.byType(VanepTimelineDot).at(1)).dy,
    );
  });

  testWidgets('each state has its color and is read with the label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      localizedHost(
        const VanepTimeline(
          entries: [
            VanepTimelineEntry(label: 'Aceita', state: VanepTimelineState.done),
            VanepTimelineEntry(label: 'Vez', state: VanepTimelineState.current),
            VanepTimelineEntry(label: 'Depois'),
            VanepTimelineEntry(label: 'Não', state: VanepTimelineState.failed),
          ],
        ),
      ),
    );

    const palette = VanepPalette.light;
    expect(
      [for (var index = 0; index < 4; index++) borderOf(tester, index)],
      [palette.success, palette.action, palette.textMuted, palette.danger],
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.bySemanticsLabel('Concluído\nAceita'), findsOneWidget);
    expect(find.bySemanticsLabel('Etapa atual\nVez'), findsOneWidget);
    expect(find.bySemanticsLabel('Próxima etapa\nDepois'), findsOneWidget);
    expect(find.bySemanticsLabel('Não concluído\nNão'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a busy step spins', (tester) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepTimeline(
          entries: [
            VanepTimelineEntry(
              label: 'Contrato quase pronto',
              state: VanepTimelineState.current,
              isBusy: true,
            ),
            VanepTimelineEntry(label: 'Você assina'),
          ],
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
