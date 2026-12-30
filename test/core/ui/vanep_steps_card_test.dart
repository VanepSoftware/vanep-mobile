import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_steps_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

import 'localized_harness.dart';

void main() {
  Future<void> pump(WidgetTester tester, VanepStepsCard card) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: Scaffold(body: SingleChildScrollView(child: card)),
        ),
      );

  testWidgets('links the steps and lights the walked stretch', (tester) async {
    await pump(
      tester,
      VanepStepsCard(
        overline: 'Cadastro · 1 de 3',
        title: 'Complete seu cadastro',
        steps: const [
          VanepStep(title: 'Um', state: VanepStepState.done),
          VanepStep(
            title: 'Dois',
            state: VanepStepState.current,
            hint: 'Ajuda',
          ),
          VanepStep(
            title: 'Três',
            state: VanepStepState.pending,
            hint: 'Oculta',
          ),
        ],
        actionLabel: 'Continuar',
        onAction: () {},
      ),
    );

    final rows = tester
        .widgetList<VanepStepRow>(find.byType(VanepStepRow))
        .toList();
    expect([for (final row in rows) row.lineAbove], [null, true, false]);
    expect([for (final row in rows) row.lineBelow], [true, false, null]);
    expect(find.text('CADASTRO · 1 DE 3'), findsOneWidget);
    expect(find.text('Ajuda'), findsOneWidget);
    expect(find.bySemanticsLabel('Um, concluída'), findsOneWidget);
    expect(find.bySemanticsLabel('Dois, etapa atual'), findsOneWidget);
    expect(find.text('Oculta'), findsNothing);
  });

  testWidgets('a step without a destination is not a button', (tester) async {
    var taps = 0;
    await pump(
      tester,
      VanepStepsCard(
        overline: 'Passos',
        title: 'Título',
        steps: [
          const VanepStep(title: 'Conta', state: VanepStepState.done),
          VanepStep(
            title: 'Endereço',
            state: VanepStepState.current,
            onTap: () => taps++,
          ),
        ],
        actionLabel: 'Continuar',
        onAction: null,
      ),
    );

    await tester.tap(find.text('Conta'));
    await tester.tap(find.text('Endereço'));

    expect(taps, 1);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('a track takes the colors of its style', (tester) async {
    const palette = VanepPalette.light;
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepStepTrack(
            style: VanepStepStyle.warning(palette),
            steps: const [
              VanepStep(title: 'Um', state: VanepStepState.done),
              VanepStep(title: 'Dois', state: VanepStepState.current),
              VanepStep(title: 'Três', state: VanepStepState.pending),
            ],
          ),
        ),
      ),
    );

    final lineColors = [
      for (final box in tester.widgetList<ColoredBox>(
        find.descendant(
          of: find.byType(VanepStepRow),
          matching: find.byType(ColoredBox),
        ),
      ))
        box.color,
    ];
    final pendingLine = VanepStepStyle.warning(palette).pendingLine;
    expect(lineColors, [
      palette.success,
      palette.success,
      pendingLine,
      pendingLine,
    ]);
    expect(tester.widget<Icon>(find.byIcon(Icons.check)).color, palette.card);
    expect(find.text('1'), findsNothing);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });
}
