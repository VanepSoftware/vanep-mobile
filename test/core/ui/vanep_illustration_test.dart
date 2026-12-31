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
    VanepIllustrationBackdrop backdrop = VanepIllustrationBackdrop.card,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: VanepIllustration(
          asset: VanepIllustrationAsset.contractSigning,
          width: 160,
          backdrop: backdrop,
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

  testWidgets('the outline follows what is behind the drawing', (tester) async {
    expect(
      colorMapperOf(await pumpDrawing(tester, theme: VanepTheme.light())),
      IllustrationColors(
        outline: VanepPalette.light.card,
        palette: VanepPalette.light,
      ),
    );
    expect(
      colorMapperOf(
        await pumpDrawing(
          tester,
          theme: VanepTheme.dark(),
          backdrop: VanepIllustrationBackdrop.page,
        ),
      ),
      IllustrationColors(
        outline: VanepPalette.dark.surface,
        palette: VanepPalette.dark,
      ),
    );
    expect(
      colorMapperOf(
        await pumpDrawing(
          tester,
          theme: VanepTheme.dark(),
          backdrop: VanepIllustrationBackdrop.brand,
        ),
      ),
      isNull,
    );
  });

  test('only the dark theme lightens the navy', () {
    Color navyIn(VanepPalette palette) => IllustrationColors(
      outline: palette.card,
      palette: palette,
    ).substitute(null, 'path', 'fill', VanepColors.brandNavy);

    expect(navyIn(VanepPalette.light), VanepColors.brandNavy);
    expect(
      navyIn(VanepPalette.dark).computeLuminance(),
      greaterThan(VanepPalette.dark.card.computeLuminance()),
    );
  });

  test('the outline takes the color of the backdrop in both themes', () {
    for (final palette in [VanepPalette.dark, VanepPalette.light]) {
      expect(
        IllustrationColors(
          outline: VanepPalette.light.surface,
          palette: palette,
        ).substitute(
          IllustrationColors.outlineId,
          'path',
          'fill',
          Colors.white,
        ),
        VanepPalette.light.surface,
      );
    }
  });
}
