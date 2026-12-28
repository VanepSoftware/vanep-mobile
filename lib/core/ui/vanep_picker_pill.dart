import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const pickerPillHeight = 46.0;

// A value the person changes in a picker, such as a time or a date.
class VanepPickerPill extends StatelessWidget {
  const VanepPickerPill({
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
    this.isHighlighted = false,
    super.key,
  });

  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  // For a value that was changed.
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: semanticsLabel,
      value: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: palette.card,
        shape: StadiumBorder(
          side: BorderSide(
            color: isHighlighted ? palette.action : palette.inputBorder,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: pickerPillHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: context.typography.cardTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isHighlighted
                          ? palette.action
                          : palette.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.expand_more,
                    size: 20,
                    color: isHighlighted
                        ? palette.action
                        : palette.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
