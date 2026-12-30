import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

// Material Symbols' "contract", missing from the Icons font of Flutter.
class VanepContractIcon extends StatelessWidget {
  const VanepContractIcon({required this.color, this.size = 20, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/contract.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
