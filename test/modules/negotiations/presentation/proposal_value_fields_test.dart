import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_value_fields.dart';

import '../../../core/ui/localized_host.dart';

void main() {
  testWidgets('reads the amount in cents and nothing from zero', (
    tester,
  ) async {
    final amounts = <int?>[];
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      localizedHost(
        ProposalAmountField(
          controller: controller,
          semanticsLabel: 'Novo valor',
          onChanged: amounts.add,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '29000');
    await tester.enterText(find.byType(TextField), '0');

    expect(amounts, [29000, null]);
  });

  testWidgets('the installments stay inside the allowed range', (tester) async {
    final changes = <int>[];
    await tester.pumpWidget(
      localizedHost(
        Column(
          children: [
            ProposalInstallmentsStepper(
              installments: 1,
              onChanged: changes.add,
            ),
            ProposalInstallmentsStepper(
              installments: proposalMaxInstallments,
              onChanged: changes.add,
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.byTooltip('Menos uma parcela').first);
    await tester.tap(find.byTooltip('Mais uma parcela').first);
    await tester.tap(find.byTooltip('Menos uma parcela').last);
    await tester.tap(find.byTooltip('Mais uma parcela').last);

    expect(changes, [2, proposalMaxInstallments - 1]);
  });
}
