import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_checkbox_tile.dart';

import 'localized_harness.dart';

void main() {
  Future<List<bool>> pumpTile(
    WidgetTester tester, {
    required bool value,
    bool enabled = true,
  }) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepCheckboxTile(
            label: 'Autorizo o compartilhamento',
            hint: 'Só para o serviço.',
            value: value,
            onChanged: enabled ? changes.add : null,
          ),
        ),
      ),
    );
    return changes;
  }

  testWidgets('tapping the label toggles the box', (tester) async {
    final changes = await pumpTile(tester, value: false);

    expect(find.text('Só para o serviço.'), findsOneWidget);
    await tester.tap(find.text('Autorizo o compartilhamento'));

    expect(changes, [true]);
  });

  testWidgets('a checked box unchecks', (tester) async {
    final changes = await pumpTile(tester, value: true);

    await tester.tap(find.byType(Checkbox));

    expect(changes, [false]);
  });

  testWidgets('a disabled box does not change', (tester) async {
    final changes = await pumpTile(tester, value: false, enabled: false);

    await tester.tap(find.text('Autorizo o compartilhamento'));

    expect(changes, isEmpty);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
  });

  testWidgets('an outlined tile has a border and a bold label', (tester) async {
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepCheckboxTile(
            label: 'Autorizo o compartilhamento',
            value: false,
            onChanged: (_) {},
            outlined: true,
          ),
        ),
      ),
    );

    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(VanepCheckboxTile),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((box.decoration! as BoxDecoration).border, isNotNull);
    final label = tester.widget<Text>(find.text('Autorizo o compartilhamento'));
    expect(label.style?.fontWeight, FontWeight.w700);
  });
}
