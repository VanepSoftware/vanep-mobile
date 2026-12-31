import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

// A plate looks the same in both themes, like the one on the van.
class VanepLicensePlate extends StatelessWidget {
  const VanepLicensePlate({required this.plate, super.key});

  final String plate;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: VanepColors.plateSurface,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: VanepColors.plateInk, width: 1.5),
      ),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ColoredBox(
              color: VanepColors.plateStrip,
              child: SizedBox(height: 6),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Text(
                formatLicensePlate(plate),
                maxLines: 1,
                textAlign: TextAlign.center,
                style: context.typography.cardTitle.copyWith(
                  fontSize: 17,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: VanepColors.plateInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String formatLicensePlate(String plate) =>
    plate.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();
