import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepEmptyMessage extends StatelessWidget {
  const VanepEmptyMessage({required this.text, this.icon, super.key});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          if (icon case final icon?)
            Icon(icon, size: 48, color: context.palette.textMuted),
          Text(
            text,
            textAlign: TextAlign.center,
            style: icon == null
                ? context.typography.body
                : context.typography.body.copyWith(
                    color: context.palette.textSecondary,
                  ),
          ),
        ],
      ),
    );
  }
}
