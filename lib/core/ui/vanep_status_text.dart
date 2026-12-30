import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepStatusText extends StatelessWidget {
  const VanepStatusText({required this.text, this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.typography.cardSubtitle.copyWith(
        color: color ?? context.palette.warning,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
