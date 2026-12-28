import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

class ClientVansEmptyView extends StatelessWidget {
  const ClientVansEmptyView({required this.onSearchVans, super.key});

  final VoidCallback onSearchVans;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 88, 12, 0),
      child: Column(
        children: [
          const VanepIllustration(
            asset: VanepIllustrationAsset.vanBlue,
            width: 190,
          ),
          const SizedBox(height: 14),
          Text(
            l10n.clientVansEmptyTitle,
            textAlign: TextAlign.center,
            style: context.typography.sheetTitle,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.clientVansEmptyMessage,
            textAlign: TextAlign.center,
            style: context.typography.body.copyWith(
              height: 1.45,
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          VanepPrimaryButton(
            label: l10n.clientVansFindVanButton,
            leadingIcon: Icons.search_rounded,
            onPressed: onSearchVans,
          ),
        ],
      ),
    );
  }
}
