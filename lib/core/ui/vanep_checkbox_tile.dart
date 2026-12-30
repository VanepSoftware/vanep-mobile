import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepCheckboxTile extends StatefulWidget {
  const VanepCheckboxTile({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.linkText,
    this.onLinkTap,
    this.outlined = false,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? hint;
  final String? linkText;
  final VoidCallback? onLinkTap;

  // A bordered box with a bold label, for a consent the screen hinges on.
  final bool outlined;

  @override
  State<VanepCheckboxTile> createState() => VanepCheckboxTileState();
}

class VanepCheckboxTileState extends State<VanepCheckboxTile> {
  final linkRecognizer = TapGestureRecognizer();

  @override
  void dispose() {
    linkRecognizer.dispose();
    super.dispose();
  }

  InlineSpan labelSpan(BuildContext context) {
    final label = widget.label;
    final linkText = widget.linkText;
    final start = linkText == null ? -1 : label.indexOf(linkText);
    if (linkText == null || start < 0) return TextSpan(text: label);
    linkRecognizer.onTap = widget.onLinkTap;
    return TextSpan(
      children: [
        TextSpan(text: label.substring(0, start)),
        TextSpan(
          text: linkText,
          recognizer: linkRecognizer,
          style: TextStyle(
            color: context.palette.action,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
        TextSpan(text: label.substring(start + linkText.length)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.onChanged;
    final hint = widget.hint;
    final value = widget.value;
    final outlined = widget.outlined;
    final radius = BorderRadius.circular(outlined ? 12 : 8);
    return InkWell(
      borderRadius: radius,
      onTap: onChanged == null ? null : () => onChanged(!value),
      child: Container(
        padding: outlined
            ? const EdgeInsets.all(14)
            : const EdgeInsets.symmetric(vertical: 6),
        decoration: outlined
            ? BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: context.palette.inputBorder),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: onChanged == null
                    ? null
                    : (checked) => onChanged(checked ?? false),
                activeColor: context.palette.action,
                checkColor: context.palette.onAction,
                side: BorderSide(color: context.palette.textSecondary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    labelSpan(context),
                    style: outlined
                        ? context.typography.fieldLabel.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          )
                        : context.typography.fieldValue,
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: 4),
                    Text(hint, style: context.typography.cardSubtitle),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
