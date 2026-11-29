import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepCheckboxTile extends StatelessWidget {
  const VanepCheckboxTile({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.outlined = false,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? hint;

  // A bordered box with a bold label, for a consent the screen hinges on.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final hint = this.hint;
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
                  Text(
                    label,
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
