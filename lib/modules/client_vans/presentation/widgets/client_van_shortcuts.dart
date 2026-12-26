import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';

class ClientVanShortcut {
  const ClientVanShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class ClientVanShortcuts extends StatelessWidget {
  const ClientVanShortcuts({required this.shortcuts, super.key});

  final List<ClientVanShortcut> shortcuts;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, shortcut) in shortcuts.indexed) ...[
          if (index > 0) const SizedBox(width: 10),
          Expanded(child: ClientVanShortcutCard(shortcut: shortcut)),
        ],
      ],
    );
  }
}

class ClientVanShortcutCard extends StatelessWidget {
  const ClientVanShortcutCard({required this.shortcut, super.key});

  final ClientVanShortcut shortcut;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: VanepCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          onTap: shortcut.onTap,
          child: Column(
            children: [
              Icon(shortcut.icon, size: 24, color: context.palette.action),
              const SizedBox(height: 14),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  shortcut.label,
                  maxLines: 1,
                  style: context.typography.ratingLabel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
