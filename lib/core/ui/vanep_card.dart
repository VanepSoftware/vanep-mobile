import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepCard extends StatelessWidget {
  const VanepCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.highlighted = false,
    this.isError = false,
    this.borderColor,
    this.color,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlighted;
  final bool isError;
  final Color? borderColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color:
          color ??
          (isError
              ? Theme.of(context).colorScheme.errorContainer
              : highlighted
              ? context.palette.actionSurface
              : context.palette.card),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        side: BorderSide(
          color:
              borderColor ??
              (isError
                  ? Theme.of(context).colorScheme.error
                  : highlighted
                  ? context.palette.action
                  : context.palette.cardBorder),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

// Rows of one card, told apart by a line from edge to edge.
class VanepDividedCard extends StatelessWidget {
  const VanepDividedCard({
    required this.children,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      padding: padding,
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(height: 1, thickness: 1, color: context.palette.divider),
            child,
          ],
        ],
      ),
    );
  }
}
