import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

class DriverAdjustmentFooter extends StatelessWidget {
  const DriverAdjustmentFooter({
    required this.onKeepCurrent,
    required this.onNewVersion,
    required this.onEndNegotiation,
    super.key,
  });

  final VoidCallback onKeepCurrent;
  final VoidCallback onNewVersion;
  final VoidCallback onEndNegotiation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: context.palette.card,
          border: Border(top: BorderSide(color: context.palette.divider)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: VanepSecondaryButton(
                    label: l10n.driverAdjustmentKeepCurrent,
                    onPressed: onKeepCurrent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: VanepPrimaryButton(
                    label: l10n.driverProposalsNewVersion,
                    onPressed: onNewVersion,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            VanepSecondaryButton(
              label: l10n.driverAdjustmentEndNegotiation,
              isDestructive: true,
              onPressed: onEndNegotiation,
            ),
          ],
        ),
      ),
    );
  }
}
