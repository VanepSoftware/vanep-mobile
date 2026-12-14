import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_bottom_nav.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

class AssistantBottomNav extends StatelessWidget {
  const AssistantBottomNav({
    required this.currentIndex,
    required this.onDestinationSelected,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return VanepBottomNav(
      currentIndex: currentIndex,
      onDestinationSelected: onDestinationSelected,
      items: [
        VanepNavItem(
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          label: l10n.navHome,
        ),
        VanepNavItem(
          icon: Icons.airport_shuttle_outlined,
          selectedIcon: Icons.airport_shuttle_rounded,
          label: l10n.navVans,
        ),
        VanepNavItem(
          icon: Icons.groups_outlined,
          selectedIcon: Icons.groups_rounded,
          label: l10n.navStudents,
        ),
      ],
    );
  }
}
