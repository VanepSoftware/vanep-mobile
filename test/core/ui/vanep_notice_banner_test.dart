import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';

import 'localized_harness.dart';

void main() {
  testWidgets('shows the title, the message and the icon', (tester) async {
    await tester.pumpWidget(
      localizedHarness(
        const Scaffold(
          body: VanepNoticeBanner(
            title: 'Aguardando liberação',
            message: 'O aceite será liberado depois.',
            icon: Icons.hourglass_empty,
          ),
        ),
      ),
    );

    expect(find.text('Aguardando liberação'), findsOneWidget);
    expect(find.text('O aceite será liberado depois.'), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
    final box = tester.widget<Container>(
      find.descendant(
        of: find.byType(VanepNoticeBanner),
        matching: find.byType(Container),
      ),
    );
    expect(
      (box.decoration! as BoxDecoration).color,
      VanepPalette.light.warningSurface,
    );
  });

  testWidgets('a banner without a title shows only the message', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHarness(
        const Scaffold(body: VanepNoticeBanner(message: 'Confirme o e-mail.')),
      ),
    );

    expect(find.text('Confirme o e-mail.'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });
}
