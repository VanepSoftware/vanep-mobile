import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';

void main() {
  Future<SvgPicture> pumpDrawing(
    WidgetTester tester, {
    required ThemeData theme,
    bool isOnBrand = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: VanepIllustration(
          asset: VanepIllustrationAsset.contractSigning,
          width: 160,
          isOnBrand: isOnBrand,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<SvgPicture>(find.byType(SvgPicture));
  }

  ColorMapper? colorMapperOf(SvgPicture picture) =>
      (picture.bytesLoader as SvgAssetLoader).colorMapper;

  test('every drawing exists with the proportion it declares', () {
    for (final asset in VanepIllustrationAsset.values) {
      final svg = File(asset.path).readAsStringSync();
      final viewBox = RegExp('viewBox="[-0-9.]+ [-0-9.]+ ([0-9.]+) ([0-9.]+)"')
          .firstMatch(svg)!;

      expect(
        double.parse(viewBox[1]!) / double.parse(viewBox[2]!),
        closeTo(asset.aspectRatio, 0.001),
        reason: asset.path,
      );
    }
  });

  testWidgets('a drawing changes its colors only on a dark card', (
    tester,
  ) async {
    expect(
      colorMapperOf(await pumpDrawing(tester, theme: VanepTheme.light())),
      isNull,
    );
    expect(
      colorMapperOf(await pumpDrawing(tester, theme: VanepTheme.dark())),
      DarkIllustrationColors(card: VanepPalette.dark.card),
    );
    expect(
      colorMapperOf(
        await pumpDrawing(tester, theme: VanepTheme.dark(), isOnBrand: true),
      ),
      isNull,
    );
  });

  test('on a dark card the outline follows it and the navy gets lighter', () {
    final colors = DarkIllustrationColors(card: VanepPalette.dark.card);
    Color substitute(Color color, {String? id, String element = 'path'}) =>
        colors.substitute(id, element, 'fill', color);

    expect(
      substitute(Colors.white, id: DarkIllustrationColors.outlineId),
      VanepPalette.dark.card,
    );
    expect(
      substitute(VanepColors.brandNavy).computeLuminance(),
      greaterThan(VanepPalette.dark.card.computeLuminance()),
    );
    expect(substitute(Colors.white), Colors.white);
  });
}
