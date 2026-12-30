import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';

const vanepBrandSurfaceRadius = 16.0;

/// The navy card of every home, as the canvas draws it (`.navy`):
/// `radial-gradient(120% 90% at 100% 0%, rgba(90,160,255,.26) 0%,
/// rgba(90,160,255,0) 55%), #022856`.
BoxDecoration vanepBrandSurfaceDecoration({
  BorderRadius borderRadius = const BorderRadius.all(
    Radius.circular(vanepBrandSurfaceRadius),
  ),
}) => BoxDecoration(
  borderRadius: borderRadius,
  // The sheen is blended into navy here because a gradient hides the color.
  gradient: RadialGradient(
    center: Alignment.topRight,
    radius: 1,
    colors: [
      Color.alphaBlend(
        VanepColors.brandSheen.withValues(alpha: 0.26),
        VanepColors.brandNavy,
      ),
      VanepColors.brandNavy,
    ],
    stops: const [0, 0.55],
    transform: const _EllipseFromCorner(widthFactor: 1.2, heightFactor: 0.9),
  ),
);

/// Stretches the unit circle at the top-right corner into an ellipse whose
/// radii are fractions of the box, like CSS `radial-gradient(120% 90% ...)`.
class _EllipseFromCorner extends GradientTransform {
  const _EllipseFromCorner({
    required this.widthFactor,
    required this.heightFactor,
  });

  final double widthFactor;
  final double heightFactor;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final shortest = math.min(bounds.width, bounds.height);
    if (shortest == 0) return Matrix4.identity();
    // RadialGradient's radius 1 spans the shortest side.
    final radius = shortest;
    return Matrix4.identity()
      ..translateByDouble(bounds.right, bounds.top, 0, 1)
      ..scaleByDouble(
        widthFactor * bounds.width / radius,
        heightFactor * bounds.height / radius,
        1,
        1,
      )
      ..translateByDouble(-bounds.right, -bounds.top, 0, 1);
  }
}
