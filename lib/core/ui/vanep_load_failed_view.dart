import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

// Every "could not load" says the same thing, so only the retry changes. It
// centers itself in a page and takes its own height inside a list.
class VanepLoadFailedView extends StatelessWidget {
  const VanepLoadFailedView({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VanepIllustration(
              asset: VanepIllustrationAsset.loadFailed,
              width: 152,
              backdrop: VanepIllustrationBackdrop.page,
            ),
            const SizedBox(height: 26),
            VanepHeroTexts(
              title: l10n.loadFailedTitle,
              text: l10n.loadFailedMessage,
              titleSize: 22,
            ),
            const SizedBox(height: 24),
            IntrinsicWidth(
              child: VanepPrimaryButton(
                label: l10n.loadFailedRetry,
                leadingIcon: Icons.refresh,
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
