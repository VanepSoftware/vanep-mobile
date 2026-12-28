import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_selector.dart';

sealed class ClientVanChoice {
  const ClientVanChoice();
}

final class ClientVanChosen extends ClientVanChoice {
  const ClientVanChosen(this.vanToken);

  final String vanToken;
}

final class AnotherVanRequested extends ClientVanChoice {
  const AnotherVanRequested();
}

Future<ClientVanChoice?> showClientVanSwitchSheet(
  BuildContext context, {
  required List<ClientVan> vans,
  required String selectedVanToken,
  required DateTime now,
}) {
  return showVanepSheet<ClientVanChoice>(
    context: context,
    builder: (_) => ClientVanSwitchSheet(
      vans: vans,
      selectedVanToken: selectedVanToken,
      now: now,
    ),
  );
}

class ClientVanSwitchSheet extends StatelessWidget {
  const ClientVanSwitchSheet({
    required this.vans,
    required this.selectedVanToken,
    required this.now,
    super.key,
  });

  final List<ClientVan> vans;
  final String selectedVanToken;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void choose(ClientVanChoice choice) => Navigator.of(context).pop(choice);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 8),
            VanepSheetHeader(title: l10n.clientVansSheetTitle(vans.length)),
            const SizedBox(height: 8),
            for (final van in vans) ...[
              ClientVanOption(
                van: van,
                pendingLabel: clientVanPendingLabel(
                  l10n,
                  clientVanStageOf(van, now),
                ),
                selected: van.token == selectedVanToken,
                onTap: () => choose(ClientVanChosen(van.token)),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            VanepPrimaryButton(
              label: l10n.clientVansHireAnother,
              leadingIcon: Icons.add,
              onPressed: () => choose(const AnotherVanRequested()),
            ),
          ],
        ),
      ),
    );
  }
}

class ClientVanOption extends StatelessWidget {
  const ClientVanOption({
    required this.van,
    required this.pendingLabel,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ClientVan van;
  final String? pendingLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final pendingLabel = this.pendingLabel;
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
            Expanded(child: ClientVanNames(van: van)),
            const SizedBox(width: 12),
            if (pendingLabel != null && !selected)
              VanepChip(
                label: pendingLabel,
                background: palette.warningSurface,
                foreground: palette.warningText,
              )
            else
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? palette.action : palette.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}
