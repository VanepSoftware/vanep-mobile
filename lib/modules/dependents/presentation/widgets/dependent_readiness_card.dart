import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_steps_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_readiness_items.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class DependentReadinessCard extends StatelessWidget {
  const DependentReadinessCard({
    required this.gaps,
    required this.onComplete,
    super.key,
  });

  final Set<ContractReadinessField> gaps;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = dependentReadinessItems(gaps);
    final labelStyle = context.typography.ratingLabel.copyWith(
      color: context.palette.warningText,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.warningSurfaceSoft,
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        border: Border.all(color: context.palette.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dependentsIncomplete.toUpperCase(),
                  style: labelStyle.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              Text(
                l10n.dependentReadinessCount(
                  countDoneReadinessItems(items),
                  items.length,
                ),
                style: labelStyle.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.dependentReadinessTitle,
            style: context.typography.cardTitle.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          VanepStepTrack(
            steps: dependentReadinessSteps(l10n, items),
            style: VanepStepStyle.warning(context.palette),
          ),
          const SizedBox(height: 12),
          VanepPrimaryButton(
            label: l10n.dependentReadinessAction,
            onPressed: onComplete,
          ),
        ],
      ),
    );
  }
}
