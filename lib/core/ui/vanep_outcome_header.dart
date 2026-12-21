import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const outcomeBadgeSize = 64.0;

const outcomeIconSize = 36.0;

const outcomeTextMaxWidth = 300.0;

enum VanepOutcomeTone { success, warning, danger }

class VanepOutcomeHeader extends StatelessWidget {
  const VanepOutcomeHeader({
    required this.icon,
    required this.tone,
    required this.title,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final VanepOutcomeTone tone;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (surface, ink) = switch (tone) {
      VanepOutcomeTone.success => (palette.successSurface, palette.success),
      VanepOutcomeTone.warning => (palette.warningSurface, palette.warningText),
      VanepOutcomeTone.danger => (palette.dangerSurface, palette.danger),
    };
    return Column(
      children: [
        Container(
          width: outcomeBadgeSize,
          height: outcomeBadgeSize,
          decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
          child: Icon(icon, size: outcomeIconSize, color: ink),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: context.typography.heading,
          ),
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: outcomeTextMaxWidth),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: context.typography.cardSubtitle.copyWith(fontSize: 14),
            ),
          ),
        ],
      ],
    );
  }
}
