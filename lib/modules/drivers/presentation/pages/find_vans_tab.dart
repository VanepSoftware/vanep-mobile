import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/drivers_home_body.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/drivers_search_field.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class FindVansTab extends StatelessWidget {
  const FindVansTab({
    required this.onSearchTapped,
    this.onDriverSelected,
    super.key,
  });

  final VoidCallback onSearchTapped;

  final ValueChanged<String>? onDriverSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        children: [
          Text(l10n.navVans, style: context.typography.pageTitle),
          const SizedBox(height: 20),
          DriversSearchField(
            hint: l10n.driverSearchHint,
            onTap: onSearchTapped,
          ),
          const SizedBox(height: 24),
          Text(
            l10n.driversSuggestionsNearYou,
            style: context.typography.sectionTitle,
          ),
          const SizedBox(height: 12),
          DriversHomeBody(onDriverSelected: onDriverSelected),
        ],
      ),
    );
  }
}
