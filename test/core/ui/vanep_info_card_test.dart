import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';

import 'localized_harness.dart';

void main() {
  testWidgets('only a line that opens has the chevron and answers the tap', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepInfoCard(
            items: [
              const VanepInfoItem(label: 'Reajuste', value: 'Sem reajuste'),
              VanepInfoItem(
                label: 'Vencimento',
                value: 'Todo dia 10',
                onTap: () => opened++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    await tester.tap(find.text('Sem reajuste'));
    expect(opened, 0);
    await tester.tap(find.text('Todo dia 10'));
    expect(opened, 1);
  });
}
