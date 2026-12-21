import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

class FindVanActionsRow extends StatelessWidget {
  const FindVanActionsRow({
    required this.appliedFiltersCount,
    required this.onSortTapped,
    required this.onFiltersTapped,
    super.key,
  });

  final int appliedFiltersCount;
  final VoidCallback onSortTapped;
  final VoidCallback onFiltersTapped;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: Icons.swap_vert_rounded,
            label: l10n.findVanSortButton,
            onTap: onSortTapped,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ActionButton(
            icon: Icons.tune_rounded,
            label: l10n.findVanFiltersButton,
            highlighted: appliedFiltersCount > 0,
            badgeCount: appliedFiltersCount,
            badgeLabel: l10n.findVanFiltersAppliedCount(appliedFiltersCount),
            onTap: onFiltersTapped,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.badgeCount = 0,
    this.badgeLabel,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  final int badgeCount;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final color = highlighted
        ? context.palette.action
        : context.palette.textPrimary;

    return Material(
      color: highlighted ? context.palette.actionSurface : context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: highlighted
              ? context.palette.actionBorder
              : context.palette.inputBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Semantics(
                  label: badgeLabel,
                  child: ExcludeSemantics(
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.palette.action,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: context.palette.onAction,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
