import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

// True when the person confirms.
Future<bool> showCancelRequestSheet(
  BuildContext context, {
  required String driverName,
}) async {
  final confirmed = await showVanepSheet<bool>(
    context: context,
    builder: (_) => CancelRequestSheet(driverName: driverName),
  );
  return confirmed ?? false;
}

class CancelRequestSheet extends StatelessWidget {
  const CancelRequestSheet({required this.driverName, super.key});

  final String driverName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 20),
            Text(
              l10n.clientProposalsCancelTitle,
              style: context.typography.sheetTitle,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.clientProposalsCancelMessage(firstNameOf(driverName)),
              style: context.typography.cardSubtitle.copyWith(
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            VanepPrimaryButton(
              label: l10n.clientProposalsCancelRequest,
              isDestructive: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 4),
            Center(
              child: VanepLinkButton(
                label: l10n.clientProposalsCancelKeep,
                color: context.palette.textSecondary,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
