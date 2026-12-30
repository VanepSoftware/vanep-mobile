import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepInlineNote extends StatelessWidget {
  const VanepInlineNote({
    required this.text,
    this.icon = Icons.info_outline,
    super.key,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.palette.textSecondary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: context.typography.cardSubtitle)),
      ],
    );
  }
}
