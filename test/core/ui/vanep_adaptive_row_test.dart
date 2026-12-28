import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_adaptive_row.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';

import 'clipped_texts.dart';
import 'localized_harness.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double scale, Widget child) async {
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Center(child: SizedBox(width: 300, child: child)),
        ),
      ),
    );
  }

  for (final (scale, stacked) in [(1.0, false), (1.15, false), (1.235, true)]) {
    testWidgets('trailing is ${stacked ? 'below' : 'beside'} at $scale', (
      tester,
    ) async {
      await pumpAt(
        tester,
        scale,
        const VanepAdaptiveRow(main: Text('Main'), trailing: Text('End')),
      );

      final main = tester.getRect(find.text('Main'));
      final trailing = tester.getRect(find.text('End'));
      expect(trailing.top >= main.bottom, stacked);
    });

    testWidgets('buttons are ${stacked ? 'stacked' : 'paired'} at $scale', (
      tester,
    ) async {
      await pumpAt(
        tester,
        scale,
        VanepButtonRow(
          buttons: [
            VanepSecondaryButton(label: 'A', onPressed: () {}),
            VanepPrimaryButton(label: 'B', onPressed: () {}),
          ],
        ),
      );

      final first = tester.getRect(find.byType(VanepSecondaryButton));
      final second = tester.getRect(find.byType(VanepPrimaryButton));
      expect(second.top >= first.bottom, stacked);
      expect(first.width, stacked ? 300 : 145);
    });
  }

  testWidgets('buttons and chips grow instead of clipping large text', (
    tester,
  ) async {
    await pumpAt(
      tester,
      3.1,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VanepPrimaryButton(label: 'Ver proposta', onPressed: () {}),
          const VanepChip(
            label: 'Novo',
            background: Colors.white,
            foreground: Colors.black,
          ),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(findClippedTexts(tester), isEmpty);
  });
}
