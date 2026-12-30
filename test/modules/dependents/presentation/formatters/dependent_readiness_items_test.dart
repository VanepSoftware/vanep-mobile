import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_steps_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_wizard_step.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_readiness_items.dart';

void main() {
  test('without gaps every item is done', () {
    final items = dependentReadinessItems(const {});

    expect(items.every((item) => item.isDone), isTrue);
    expect(countDoneReadinessItems(items), 4);
  });

  test('a missing field is not done', () {
    final items = dependentReadinessItems(const {
      ContractReadinessField.school,
      ContractReadinessField.schoolDays,
    });

    expect([for (final item in items) item.isDone], [true, false, false, true]);
    expect(countDoneReadinessItems(items), 2);
  });

  test('the checklist follows the order of the creation', () {
    final items = dependentReadinessItems(const {});

    expect(
      [for (final item in items) item.step],
      const [
        DependentWizardStep.personalData,
        DependentWizardStep.school,
        DependentWizardStep.schoolDays,
        DependentWizardStep.pickup,
      ],
    );
  });

  test('the highlighted step is the first one the wizard opens', () {
    final l10n = lookupAppLocalizations(const Locale('pt'));
    const fields = [
      ContractReadinessField.birthDate,
      ContractReadinessField.school,
      ContractReadinessField.schoolDays,
      ContractReadinessField.address,
    ];

    for (var mask = 1; mask < 1 << fields.length; mask++) {
      final gaps = {
        for (final (index, field) in fields.indexed)
          if (mask & (1 << index) != 0) field,
      };
      final highlighted = dependentReadinessSteps(
        l10n,
        dependentReadinessItems(gaps),
      ).singleWhere((step) => step.state == VanepStepState.current);

      expect(
        highlighted.title,
        dependentReadinessItemLabel(l10n, dependentWizardStepsFor(gaps).first),
        reason: 'missing: $gaps',
      );
    }
  });

  test('the missing steps come in the order of the creation', () {
    expect(
      dependentWizardStepsFor(const {
        ContractReadinessField.address,
        ContractReadinessField.school,
        ContractReadinessField.birthDate,
      }),
      const [
        DependentWizardStep.personalData,
        DependentWizardStep.school,
        DependentWizardStep.pickup,
      ],
    );
  });

  test('client fields never become a step', () {
    expect(
      dependentWizardStepsFor(const {
        ContractReadinessField.phone,
        ContractReadinessField.document,
      }),
      isEmpty,
    );
  });
}
