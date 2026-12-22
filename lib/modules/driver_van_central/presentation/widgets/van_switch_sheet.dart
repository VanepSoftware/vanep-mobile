import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_selected_card.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

sealed class VanSwitchChoice {
  const VanSwitchChoice();
}

final class VanChosen extends VanSwitchChoice {
  const VanChosen(this.vanToken);

  final String vanToken;
}

final class NewVanRequested extends VanSwitchChoice {
  const NewVanRequested();
}

Future<VanSwitchChoice?> showVanSwitchSheet(
  BuildContext context, {
  required List<DriverVan> vans,
  required String? selectedVanToken,
}) {
  return showVanepSheet<VanSwitchChoice>(
    context: context,
    builder: (_) =>
        VanSwitchSheet(vans: vans, selectedVanToken: selectedVanToken),
  );
}

class VanSwitchSheet extends StatelessWidget {
  const VanSwitchSheet({
    required this.vans,
    required this.selectedVanToken,
    super.key,
  });

  final List<DriverVan> vans;
  final String? selectedVanToken;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void choose(VanSwitchChoice choice) => Navigator.of(context).pop(choice);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 8),
            VanepSheetHeader(title: l10n.vanCentralMyVans),
            const SizedBox(height: 8),
            for (final van in vans) ...[
              VanSwitchOption(
                van: van,
                selected: van.token == selectedVanToken,
                onTap: () => choose(VanChosen(van.token)),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            VanepSecondaryButton(
              label: l10n.vanCentralAddVan,
              icon: Icons.add,
              onPressed: () => choose(const NewVanRequested()),
            ),
          ],
        ),
      ),
    );
  }
}

class VanSwitchOption extends StatelessWidget {
  const VanSwitchOption({
    required this.van,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final DriverVan van;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: VanepOutlinedPanel(
        highlighted: selected,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            VanepIconBadge(
              icon: Icons.airport_shuttle,
              size: 44,
              tone: selected
                  ? VanepIconBadgeTone.tinted
                  : VanepIconBadgeTone.neutral,
            ),
            const SizedBox(width: 12),
            Expanded(child: VanNameAndPlate(van: van)),
            const SizedBox(width: 12),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected
                  ? context.palette.action
                  : context.palette.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
