import 'package:flutter/material.dart';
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

  testWidgets('an action under the message reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepNoticeBanner(
            title: 'Cadastre seu endereço para enviar',
            message: 'Ele vai no contrato.',
            actionLabel: 'Cadastrar endereço',
            onAction: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cadastrar endereço'));

    expect(taps, 1);
  });
}
