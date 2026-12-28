import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';

class VanepShortcut {
  const VanepShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class VanepShortcutGrid extends StatelessWidget {
  const VanepShortcutGrid({required this.shortcuts, super.key});

  final List<VanepShortcut> shortcuts;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < shortcuts.length; index += 2) ...[
          if (index > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: VanepShortcutTile(shortcut: shortcuts[index])),
                const SizedBox(width: 12),
                Expanded(
                  child: index + 1 < shortcuts.length
                      ? VanepShortcutTile(shortcut: shortcuts[index + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class VanepShortcutTile extends StatelessWidget {
  const VanepShortcutTile({required this.shortcut, super.key});

  final VanepShortcut shortcut;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: VanepCard(
        onTap: shortcut.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(shortcut.icon, size: 24, color: context.palette.action),
            const SizedBox(height: 12),
            Text(shortcut.label, style: context.typography.sectionTitle),
          ],
        ),
      ),
    );
  }
}
