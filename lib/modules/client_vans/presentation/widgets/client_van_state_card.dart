import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_card_frame.dart';

class ClientVanStep {
  const ClientVanStep({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
}

// A van that has nothing to run yet, or anymore: where it stands and what comes
// next.
class ClientVanStateCard extends StatelessWidget {
  const ClientVanStateCard({
    required this.illustration,
    required this.title,
    this.message,
    this.mainStep,
    this.otherStep,
    super.key,
  });

  final Widget illustration;
  final String title;
  final String? message;
  final ClientVanStep? mainStep;
  final ClientVanStep? otherStep;

  static const illustrationWidth = 176.0;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    final mainStep = this.mainStep;
    final otherStep = this.otherStep;
    return ClientVanCardFrame(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
      child: Column(
        children: [
          illustration,
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.typography.heading.copyWith(
              fontSize: 22,
              height: 1.25,
              letterSpacing: -0.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: context.typography.body.copyWith(
                  height: 1.5,
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (mainStep != null)
            VanepPrimaryButton(
              label: mainStep.label,
              leadingIcon: mainStep.icon,
              onPressed: mainStep.onTap,
            ),
          if (otherStep != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: VanepLinkButton(
                label: otherStep.label,
                leadingIcon: otherStep.icon,
                onPressed: otherStep.onTap,
              ),
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// The calendar page of the last day of the contract.
class ClosingDayIllustration extends StatelessWidget {
  const ClosingDayIllustration({required this.day, super.key});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const width = ClientVanStateCard.illustrationWidth;
    const asset = VanepIllustrationAsset.contractClosed;
    const height = width / 160 * 110;
    Widget write(
      String text, {
      required double centerY,
      required TextStyle style,
    }) {
      return Align(
        alignment: Alignment(0, centerY * 2 - 1),
        child: Text(text, style: style, textScaler: TextScaler.noScaling),
      );
    }

    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const VanepIllustration(asset: asset, width: width),
            write(
              formatShortMonth(l10n, day).toUpperCase(),
              centerY: 0.25,
              style: context.typography.overline.copyWith(
                fontSize: 13,
                height: 1,
                color: VanepColors.onBrand,
              ),
            ),
            write(
              '${day.day}',
              centerY: 0.66,
              style: context.typography.pageTitle.copyWith(
                fontSize: 42,
                height: 1,
                letterSpacing: -1,
                color: VanepColors.brandNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
