import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';

import 'localized_harness.dart';

void main() {
  Future<void> pumpBanner(WidgetTester tester, VanepNoticeBanner banner) {
    return tester.pumpWidget(localizedHarness(Scaffold(body: banner)));
  }

  testWidgets('a yellow card with the icon, the title and the message', (
    tester,
  ) async {
    await pumpBanner(
      tester,
      const VanepNoticeBanner(
        title: 'Aguardando liberação',
        message: 'O aceite será liberado depois.',
        icon: Icons.hourglass_top,
      ),
    );

    expect(find.text('Aguardando liberação'), findsOneWidget);
    expect(find.text('O aceite será liberado depois.'), findsOneWidget);
    final icon = tester.widget<Icon>(find.byIcon(Icons.hourglass_top));
    expect(icon.color, VanepPalette.light.warningText);
    final card = tester.widget<Material>(
      find.descendant(
        of: find.byType(VanepNoticeBanner),
        matching: find.byType(Material),
      ),
    );
    expect(card.color, VanepPalette.light.warningSurface);
    expect(
      (card.shape! as RoundedRectangleBorder).side.color,
      VanepPalette.light.warningBorder,
    );
    final title = tester.widget<Text>(find.text('Aguardando liberação'));
    expect(title.style?.color, VanepPalette.light.warningInk);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('a notice can be only a message or only a title', (tester) async {
    await pumpBanner(
      tester,
      const VanepNoticeBanner(message: 'Confirme o e-mail.'),
    );
    expect(find.byType(Text), findsOneWidget);

    await pumpBanner(
      tester,
      const VanepNoticeBanner(title: 'Aguardando Paula assinar'),
    );
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('a notice that leads somewhere is tapped whole, with a chevron', (
    tester,
  ) async {
    var taps = 0;
    await pumpBanner(
      tester,
      VanepNoticeBanner(
        title: 'Cadastre seu endereço',
        message: 'Necessário para enviar a proposta.',
        onTap: () => taps++,
      ),
    );

    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await tester.tap(find.text('Necessário para enviar a proposta.'));

    expect(taps, 1);
  });

  testWidgets('an info notice is blue, with a spinner in place of the icon', (
    tester,
  ) async {
    await pumpBanner(
      tester,
      const VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        leading: CircularProgressIndicator(),
        title: 'Gerando o documento do contrato',
        message: 'Leva só alguns segundos.',
      ),
    );

    final card = tester.widget<Material>(
      find.descendant(
        of: find.byType(VanepNoticeBanner),
        matching: find.byType(Material),
      ),
    );
    expect(card.color, VanepPalette.light.infoSurface);
    expect(
      (card.shape! as RoundedRectangleBorder).side.color,
      VanepPalette.light.infoBorder,
    );
    final title = tester.widget<Text>(
      find.text('Gerando o documento do contrato'),
    );
    expect(title.style?.color, VanepPalette.light.infoInk);
    final message = tester.widget<Text>(find.text('Leva só alguns segundos.'));
    expect(message.style?.color, VanepPalette.light.infoText);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsNothing);
  });

  testWidgets('a notice action is a button inside the notice', (tester) async {
    var refreshed = 0;
    await pumpBanner(
      tester,
      VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        title: 'Está demorando mais que o normal',
        message: 'Pode continuar usando o app.',
        actionLabel: 'Atualizar',
        actionIcon: Icons.refresh,
        onAction: () => refreshed++,
      ),
    );

    expect(find.byIcon(Icons.chevron_right), findsNothing);
    await tester.tap(find.text('Atualizar'));
    expect(refreshed, 1);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });

  testWidgets('a danger notice is red', (tester) async {
    await pumpBanner(
      tester,
      const VanepNoticeBanner(
        tone: VanepNoticeTone.danger,
        icon: Icons.error_outline,
        message: 'Não conseguimos registrar a recusa agora.',
      ),
    );

    final card = tester.widget<Material>(
      find.descendant(
        of: find.byType(VanepNoticeBanner),
        matching: find.byType(Material),
      ),
    );
    expect(card.color, VanepPalette.light.dangerSurface);
    expect(
      (card.shape! as RoundedRectangleBorder).side.color,
      VanepPalette.light.dangerBorder,
    );
    final message = tester.widget<Text>(
      find.text('Não conseguimos registrar a recusa agora.'),
    );
    expect(message.style?.color, VanepPalette.light.dangerText);
    final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
    expect(icon.color, VanepPalette.light.danger);
  });
}
