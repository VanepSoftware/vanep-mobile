import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_deadline_card.dart';
import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';

import 'localized_host.dart';

void main() {
  VanepIllustration drawingOf(WidgetTester tester) =>
      tester.widget(find.byType(VanepIllustration));

  testWidgets('on the page: drawing, title and text, with no card', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepHero(
          illustration: VanepIllustrationAsset.proposalAccepted,
          title: 'Proposta aceita!',
          text: 'Agora falta assinar o contrato.',
        ),
      ),
    );

    expect(find.text('Proposta aceita!'), findsOneWidget);
    expect(find.text('Agora falta assinar o contrato.'), findsOneWidget);
    expect(find.byType(VanepCard), findsNothing);
    expect(drawingOf(tester).backdrop, VanepIllustrationBackdrop.page);
  });

  testWidgets('in a card, with the deadline under the title', (tester) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepHeroCard(
          illustration: VanepIllustrationAsset.contractSigning,
          title: 'Sua vez de assinar',
          deadline: VanepDeadlineCard(
            text: 'O prazo é sábado, 05/12, às 14:30.',
          ),
        ),
      ),
    );

    expect(drawingOf(tester).backdrop, VanepIllustrationBackdrop.card);
    expect(
      tester.getTopLeft(find.byType(VanepDeadlineCard)).dy,
      greaterThan(tester.getBottomLeft(find.text('Sua vez de assinar')).dy),
    );
  });

  testWidgets('the deadline is yellow and red in the last hours', (
    tester,
  ) async {
    Future<Color> surfaceWhen({required bool isUrgent}) async {
      await tester.pumpWidget(
        localizedHost(
          VanepDeadlineCard(text: 'Faltam 5 horas.', isUrgent: isUrgent),
        ),
      );
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(VanepDeadlineCard),
          matching: find.byType(Container),
        ),
      );
      return (box.decoration! as BoxDecoration).color!;
    }

    expect(
      await surfaceWhen(isUrgent: false),
      VanepPalette.light.warningSurface,
    );
    expect(await surfaceWhen(isUrgent: true), VanepPalette.light.dangerSurface);
  });

  testWidgets('fits a narrow screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHost(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: VanepHeroCard(
            illustration: VanepIllustrationAsset.contractSigning,
            title: 'O prazo para assinar terminou',
            text: 'O contrato vai ser cancelado em instantes.',
            deadline: VanepDeadlineCard(
              text: 'O prazo é sábado, 05/12, às 14:30.',
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
