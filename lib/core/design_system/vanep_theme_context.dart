import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_typography.dart';

const largeTextThreshold = 1.2;

extension VanepThemeContext on BuildContext {
  VanepPalette get palette =>
      Theme.of(this).extension<VanepPalette>() ?? VanepPalette.light;

  VanepTypography get typography => VanepTypography(palette);

  bool get usesLargeText =>
      MediaQuery.textScalerOf(this).scale(16) >= 16 * largeTextThreshold;

  SystemUiOverlayStyle get surfaceOverlayStyle =>
      Theme.of(this).brightness == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;
}
