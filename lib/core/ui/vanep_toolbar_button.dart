import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_count_badge.dart';

class VanepToolbarButton extends StatelessWidget {
  const VanepToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.badgeCount = 0,
    this.badgeLabel,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  final int badgeCount;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final color = highlighted
        ? context.palette.action
        : context.palette.textPrimary;

    return Material(
      // Opaque, since the button can float over a list.
      color: highlighted
          ? Color.alphaBlend(
              context.palette.actionSurface,
              context.palette.card,
            )
          : context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: highlighted
              ? context.palette.actionBorder
              : context.palette.inputBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                if (badgeCount > 0) ...[
                  const SizedBox(width: 6),
                  Semantics(
                    label: badgeLabel,
                    child: ExcludeSemantics(
                      child: VanepCountBadge(count: badgeCount),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
