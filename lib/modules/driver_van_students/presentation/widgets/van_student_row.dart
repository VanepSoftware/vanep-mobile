import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

class VanStudentRow extends StatelessWidget {
  const VanStudentRow({
    required this.name,
    required this.subtitle,
    required this.onTap,
    this.isPending = false,
    this.trailing,
    super.key,
  });

  final String name;
  final String subtitle;
  final VoidCallback onTap;
  final bool isPending;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            VanepAvatar(
              size: 40,
              initials: initialsOf(name),
              backgroundColor: context.palette.surface,
              foregroundColor: context.palette.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(name, style: context.typography.cardTitle),
                      if (isPending) const VanStudentPendingMark(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: context.typography.cardSubtitle),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing],
          ],
        ),
      ),
    );
  }
}

class VanStudentPendingMark extends StatelessWidget {
  const VanStudentPendingMark({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: context.palette.warning,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          l10n.vanStudentsPendingMark,
          style: context.typography.ratingLabel.copyWith(
            fontSize: 12,
            color: context.palette.warningText,
          ),
        ),
      ],
    );
  }
}

class VanStudentsCard extends StatelessWidget {
  const VanStudentsCard({
    required this.rows,
    this.highlighted = false,
    super.key,
  });

  final List<Widget> rows;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return VanepCard(
      padding: EdgeInsets.zero,
      color: highlighted ? palette.infoSurface : null,
      borderColor: highlighted ? palette.infoBorder : null,
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              Divider(
                height: 1,
                color: highlighted ? palette.infoBorder : palette.divider,
              ),
            row,
          ],
        ],
      ),
    );
  }
}
