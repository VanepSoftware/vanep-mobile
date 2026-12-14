import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_steps_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/today_section.dart';

String firstStepTitle(AppLocalizations l10n, FirstStep step) {
  return switch (step) {
    FirstStep.account => l10n.clientHomeFirstStepAccount,
    FirstStep.address => l10n.clientHomeFirstStepAddress,
    FirstStep.dependents => l10n.clientHomeFirstStepDependents,
  };
}

String? firstStepHint(AppLocalizations l10n, FirstStep step) {
  return switch (step) {
    FirstStep.account => null,
    FirstStep.address => l10n.clientHomeFirstStepAddressHint,
    FirstStep.dependents => l10n.clientHomeFirstStepDependentsHint,
  };
}

class FirstStepsCard extends StatelessWidget {
  const FirstStepsCard({
    required this.steps,
    required this.onAddAddressTapped,
    required this.onAddDependentTapped,
    super.key,
  });

  final FirstStepsSection steps;
  final VoidCallback onAddAddressTapped;
  final VoidCallback onAddDependentTapped;

  VoidCallback? openStep(FirstStep step) => switch (step) {
    FirstStep.account => null,
    FirstStep.address => onAddAddressTapped,
    FirstStep.dependents => onAddDependentTapped,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final current = steps.currentStep;
    return VanepStepsCard(
      overline: l10n.clientHomeFirstStepsProgress(
        steps.completedSteps,
        FirstStepsSection.totalSteps,
      ),
      title: l10n.clientHomeFirstStepsTitle,
      steps: [
        for (final step in FirstStep.values)
          VanepStep(
            title: firstStepTitle(l10n, step),
            hint: step == current ? firstStepHint(l10n, step) : null,
            state: steps.isStepDone(step)
                ? VanepStepState.done
                : step == current
                ? VanepStepState.current
                : VanepStepState.pending,
            onTap: openStep(step),
          ),
      ],
      actionLabel: l10n.vanepStepsContinue,
      // The card leaves the home once every step is done.
      onAction: current == null ? null : openStep(current),
    );
  }
}
