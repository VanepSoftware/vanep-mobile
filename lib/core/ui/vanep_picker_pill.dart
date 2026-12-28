import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const pickerPillHeight = 34.0;

// Room around the pill that also answers the tap.
const pickerPillTapMargin = 6.0;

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

  // For a value that was changed or is still to be chosen.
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: pickerPillTapMargin),
          child: Material(
            color: palette.card,
            shape: StadiumBorder(side: BorderSide(color: palette.inputBorder)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: pickerPillHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: context.typography.fieldLabel.copyWith(
                          fontSize: 14,
                          color: isHighlighted
                              ? palette.action
                              : palette.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.expand_more,
                        size: 16,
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
        ),
      ),
    );
  }
}
