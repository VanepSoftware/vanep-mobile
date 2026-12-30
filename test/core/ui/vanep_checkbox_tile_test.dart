import 'package:material_ui/material_ui.dart';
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

  testWidgets('a link inside the label opens without toggling the box', (
    tester,
  ) async {
    var links = 0;
    final changes = <bool>[];
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepCheckboxTile(
            label: 'Li e concordo, incluindo as cláusulas em destaque.',
            linkText: 'cláusulas em destaque',
            onLinkTap: () => links++,
            value: false,
            onChanged: changes.add,
          ),
        ),
      ),
    );

    expect(
      find.text(
        'Li e concordo, incluindo as cláusulas em destaque.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    await tester.tapOnText(find.textRange.ofSubstring('cláusulas em destaque'));
    await tester.pump();

    expect(links, 1);
    expect(changes, isEmpty);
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
    final label = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(VanepCheckboxTile),
            matching: find.byType(RichText),
          )
          .first,
    );
    expect(label.text.style?.fontWeight, FontWeight.w700);
  });
}
