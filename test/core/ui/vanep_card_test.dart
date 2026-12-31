import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';

Widget cardHarness({
  bool highlighted = false,
  bool isError = false,
  ThemeData? theme,
  VoidCallback? onTap,
}) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: VanepCard(
        highlighted: highlighted,
        isError: isError,
        onTap: onTap,
        child: const Text('conteudo'),
      ),
    ),
  );
}

Material cardMaterial(WidgetTester tester) {
  return tester.widget<Material>(
    find
        .ancestor(of: find.text('conteudo'), matching: find.byType(Material))
        .first,
  );
}

RoundedRectangleBorder cardShape(WidgetTester tester) {
  return cardMaterial(tester).shape! as RoundedRectangleBorder;
}

void main() {
  testWidgets('paints a flat outlined surface without elevation', (
    tester,
  ) async {
    await tester.pumpWidget(cardHarness());

    final material = cardMaterial(tester);
    expect(material.color, VanepPalette.light.card);
    expect(material.elevation, 0);
    expect(cardShape(tester).side.color, VanepPalette.light.cardBorder);
  });

  testWidgets('switches to the action outline when highlighted', (
    tester,
  ) async {
    await tester.pumpWidget(cardHarness(highlighted: true));

    expect(cardMaterial(tester).color, VanepPalette.light.actionSurface);
    expect(cardShape(tester).side.color, VanepPalette.light.action);
  });

  testWidgets('reports taps when a callback is given', (tester) async {
    var taps = 0;
    await tester.pumpWidget(cardHarness(onTap: () => taps++));

    await tester.tap(find.text('conteudo'));

    expect(taps, 1);
  });

  testWidgets('uses palette danger tokens when isError is true in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardHarness(isError: true, theme: VanepTheme.dark()),
    );

    expect(cardMaterial(tester).color, VanepPalette.dark.dangerSurface);
    expect(cardShape(tester).side.color, VanepPalette.dark.dangerBorder);
  });
}
