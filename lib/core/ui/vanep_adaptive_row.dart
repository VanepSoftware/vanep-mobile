import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepAdaptiveRow extends StatelessWidget {
  const VanepAdaptiveRow({
    required this.main,
    required this.trailing,
    this.spacing = 0,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    super.key,
  });

  final Widget main;
  final Widget trailing;
  final double spacing;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    if (context.usesLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [main, trailing],
      );
    }
    return Row(
      crossAxisAlignment: crossAxisAlignment,
      spacing: spacing,
      children: [
        Expanded(child: main),
        trailing,
      ],
    );
  }
}

class VanepButtonRow extends StatelessWidget {
  const VanepButtonRow({required this.buttons, super.key});

  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) {
    if (context.usesLargeText) return Column(spacing: 10, children: buttons);
    return Row(
      spacing: 10,
      children: [for (final button in buttons) Expanded(child: button)],
    );
  }
}
