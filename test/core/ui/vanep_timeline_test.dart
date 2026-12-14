import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';

void main() {
  Future<void> pumpTimeline(
    WidgetTester tester,
    List<VanepTimelineEntry> entries, {
    VanepTimelineMarker marker = VanepTimelineMarker.dot,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VanepTimeline(
            entries: entries,
            marker: marker,
            currentSemanticLabel: 'Etapa atual',
          ),
        ),
      ),
    );
  }

  Color colorOfText(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color!;

  FontWeight weightOfText(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.fontWeight!;

  testWidgets('shows each label with its support line and badge', (
    tester,
  ) async {
    await pumpTimeline(tester, [
      const VanepTimelineEntry(
        label: 'Aceite da proposta',
        detail: '01/12 às 10:12',
        state: VanepTimelineState.done,
      ),
      VanepTimelineEntry(
        label: 'Documento do contrato',
        state: VanepTimelineState.current,
        trailing: const Text('Gerando…'),
      ),
    ]);

    expect(find.text('Aceite da proposta'), findsOneWidget);
    expect(find.text('01/12 às 10:12'), findsOneWidget);
    expect(find.text('Gerando…'), findsOneWidget);
  });

  testWidgets('joins the dots, with no line after the last one', (
    tester,
  ) async {
    await pumpTimeline(tester, const [
      VanepTimelineEntry(label: 'A', state: VanepTimelineState.done),
      VanepTimelineEntry(label: 'B'),
      VanepTimelineEntry(label: 'C'),
    ]);

    expect(
      find.byKey(const ValueKey('vanep-timeline-connector')),
      findsNWidgets(2),
    );
  });

  group('with dots', () {
    testWidgets('the current step is blue and bold, a done one is quiet', (
      tester,
    ) async {
      await pumpTimeline(tester, const [
        VanepTimelineEntry(label: 'Feito', state: VanepTimelineState.done),
        VanepTimelineEntry(label: 'Agora', state: VanepTimelineState.current),
        VanepTimelineEntry(label: 'Depois'),
      ]);

      expect(colorOfText(tester, 'Feito'), VanepPalette.light.textSecondary);
      expect(weightOfText(tester, 'Agora'), FontWeight.w700);
      expect(colorOfText(tester, 'Depois'), VanepPalette.light.textPrimary);
      final dots = tester.widgetList<VanepCurrentDot>(
        find.byType(VanepCurrentDot),
      );
      expect(dots.map((dot) => dot.isCurrent), [true, false]);
      expect(find.bySemanticsLabel('Etapa atual'), findsOneWidget);
    });
  });

  group('with icons', () {
    testWidgets('each state has its icon and tone', (tester) async {
      await pumpTimeline(tester, marker: VanepTimelineMarker.icon, const [
        VanepTimelineEntry(label: 'Assinou', state: VanepTimelineState.done),
        VanepTimelineEntry(label: 'Na vez', state: VanepTimelineState.current),
        VanepTimelineEntry(label: 'Sem vez'),
        VanepTimelineEntry(
          label: 'Cancelado',
          state: VanepTimelineState.failed,
          isEmphasized: true,
        ),
      ]);

      expect(
        tester.widget<Icon>(find.byIcon(Icons.check)).color,
        VanepPalette.light.success,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.hourglass_top)).color,
        VanepPalette.light.warningText,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.remove)).color,
        VanepPalette.light.avatarGrayText,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.close)).color,
        VanepPalette.light.danger,
      );
      expect(find.byType(VanepCurrentDot), findsNothing);
    });

    testWidgets('an emphasized line is bold and the others are quiet', (
      tester,
    ) async {
      await pumpTimeline(tester, marker: VanepTimelineMarker.icon, const [
        VanepTimelineEntry(label: 'Sem vez'),
        VanepTimelineEntry(
          label: 'Cancelado',
          state: VanepTimelineState.failed,
          isEmphasized: true,
        ),
      ]);

      expect(colorOfText(tester, 'Sem vez'), VanepPalette.light.textSecondary);
      expect(weightOfText(tester, 'Cancelado'), FontWeight.w700);
      expect(colorOfText(tester, 'Cancelado'), VanepPalette.light.textPrimary);
    });
  });

  testWidgets('a done dot is green and a failed one is red', (tester) async {
    await pumpTimeline(tester, const [
      VanepTimelineEntry(label: 'Feito', state: VanepTimelineState.done),
      VanepTimelineEntry(label: 'Falhou', state: VanepTimelineState.failed),
    ]);

    final colors = [
      for (final dot in tester.widgetList<VanepTimelineDot>(
        find.byType(VanepTimelineDot),
      ))
        ((tester.widget<Container>(
                  find.descendant(
                    of: find.byWidget(dot),
                    matching: find.byType(Container),
                  ),
                )).decoration!
                as BoxDecoration)
            .color,
    ];
    expect(colors, [VanepPalette.light.success, VanepPalette.light.danger]);
  });

  testWidgets('the dark theme uses the dark palette', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VanepTheme.dark(),
        home: const Scaffold(
          body: VanepTimeline(
            marker: VanepTimelineMarker.icon,
            entries: [
              VanepTimelineEntry(
                label: 'Assinou',
                state: VanepTimelineState.done,
              ),
              VanepTimelineEntry(label: 'Sem vez'),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.widget<Icon>(find.byIcon(Icons.check)).color,
      VanepPalette.dark.success,
    );
    expect(colorOfText(tester, 'Sem vez'), VanepPalette.dark.textSecondary);
  });

  testWidgets('the state is read before the label', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpTimeline(tester, marker: VanepTimelineMarker.icon, const [
      VanepTimelineEntry(
        label: 'Sua assinatura',
        state: VanepTimelineState.done,
        semanticLabel: 'Concluído',
      ),
    ]);

    expect(find.bySemanticsLabel('Concluído, Sua assinatura'), findsOneWidget);
    semantics.dispose();
  });
}
