import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/widgets/driver_vans_section.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class DriverVansPage extends StatelessWidget {
  const DriverVansPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: AppBar(title: Text(l10n.driverVansMyVans)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: const [DriverVansSection()],
      ),
    );
  }
}
