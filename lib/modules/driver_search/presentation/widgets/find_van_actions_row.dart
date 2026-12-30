import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_toolbar_button.dart';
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
          child: VanepToolbarButton(
            icon: Icons.swap_vert_rounded,
            label: l10n.findVanSortButton,
            onTap: onSortTapped,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: VanepToolbarButton(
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
