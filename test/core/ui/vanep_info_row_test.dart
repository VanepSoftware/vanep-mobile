import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';

import 'localized_harness.dart';

void main() {
  testWidgets('shows the label and each value on its own line', (tester) async {
    await tester.pumpWidget(
      localizedHarness(
        const Scaffold(
          body: VanepInfoRow(
            label: 'Embarque',
            values: ['Seg ~06:40', 'Ter ~07:00'],
          ),
        ),
      ),
    );

    expect(find.text('Embarque'), findsOneWidget);
    expect(find.text('Seg ~06:40'), findsOneWidget);
    expect(find.text('Ter ~07:00'), findsOneWidget);
  });
}
