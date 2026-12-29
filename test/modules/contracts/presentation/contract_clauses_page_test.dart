import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_clauses_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';

void main() {
  testWidgets('the clauses page lists each clause as the back sent it', (
    tester,
  ) async {
    final summary = TestContractSummary(
      clauses: const [
        TestContractClause(),
        TestContractClause(
          key: ContractClauseKey.latePayment,
          title: 'Atraso no pagamento',
          text: 'Multa de 2% e juros de 1% ao mês.',
        ),
      ],
    );

    await tester.pumpWidget(
      localizedHarness(ContractClausesPage(summary: summary)),
    );

    expect(find.text('Cláusulas em destaque'), findsOneWidget);
    expect(
      find.text(
        'Cláusulas que limitam direitos do contratante, em destaque conforme '
        'o Código de Defesa do Consumidor (art. 54, § 4º).',
      ),
      findsOneWidget,
    );
    expect(find.text('Parcelas'), findsOneWidget);
    expect(find.text('Atraso no pagamento'), findsOneWidget);
    expect(find.text('Multa de 2% e juros de 1% ao mês.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Parcelas')).dy,
      lessThan(tester.getTopLeft(find.text('Atraso no pagamento')).dy),
    );
  });
}
