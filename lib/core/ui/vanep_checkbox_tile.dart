import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepCheckboxTile extends StatelessWidget {
  const VanepCheckboxTile({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final hint = this.hint;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onChanged == null ? null : () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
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
                  Text(label, style: context.typography.fieldValue),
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
