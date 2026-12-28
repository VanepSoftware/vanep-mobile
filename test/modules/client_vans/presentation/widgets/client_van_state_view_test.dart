import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_view.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../../../contracts/contracts_fixtures.dart';
import '../../fixtures/client_vans_fixture.dart';
import '../../support/client_vans_harness.dart';

void main() {
  late RecordedVanActions recorded;

  setUp(() => recorded = RecordedVanActions());

  Future<void> pumpVan(WidgetTester tester, ClientVan van) {
    useTestScreen(tester);
    return tester.pumpWidget(
      clientVansApp(
        Scaffold(
          body: SingleChildScrollView(
            child: ClientVanView(
              van: van,
              now: testVansNow,
              actions: recorded.actions,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tapSteps(WidgetTester tester, List<String> labels) async {
    for (final label in labels) {
      await tester.tap(find.text(label));
      await tester.pump();
    }
  }

  testWidgets('a quote leads to the conversation', (tester) async {
    await pumpVan(tester, testNegotiatingVan());

    expect(find.text('Orçamento em andamento'), findsOneWidget);
    await tapSteps(tester, ['Conversar com Rita Moraes']);
    expect(recorded.calls, ['chat link-negotiation']);
  });

  testWidgets('a contract being prepared has nothing to sign yet', (
    tester,
  ) async {
    await pumpVan(tester, testVan(status: ContractStatus.awaitingSignatures));

    expect(find.text('Preparando o contrato...'), findsOneWidget);
    expect(find.text('Conversar com Carlos Souza'), findsOneWidget);
    expect(find.text('Revisar e assinar'), findsNothing);
  });

  testWidgets('your signature opens the contract and tells the deadline', (
    tester,
  ) async {
    await pumpVan(tester, testVanAwaitingYou());

    expect(find.text('Falta você assinar'), findsOneWidget);
    expect(
      find.text('Assine até amanhã às 15:10 para garantir a vaga de Júlia.'),
      findsOneWidget,
    );
    expect(find.text('Ligar'), findsNothing);
    await tapSteps(tester, ['Revisar e assinar', 'Conversar com Rita Moraes']);
    expect(recorded.calls, ['contract contract-of-link-2', 'chat link-2']);
  });

  testWidgets('a passed deadline does not ask for the signature', (
    tester,
  ) async {
    await pumpVan(
      tester,
      testVanAwaitingYou(deadlineAt: DateTime(2026, 10, 6)),
    );

    expect(find.text('O prazo terminou'), findsOneWidget);
    expect(find.text('Revisar e assinar'), findsNothing);
  });

  testWidgets('the signature of the driver is only waited for', (tester) async {
    await pumpVan(
      tester,
      testVan(
        driverName: 'Rita Moraes',
        status: ContractStatus.awaitingSignatures,
        signature: TestContractSignature(
          status: SignatureStatus.awaitingDriver,
          deadlineAt: DateTime(2026, 10, 7, 15, 10),
        ),
      ),
    );

    expect(find.text('Aguardando Rita Moraes assinar'), findsOneWidget);
    expect(
      find.text('Você já assinou. O prazo é hoje às 15:10.'),
      findsOneWidget,
    );
    expect(find.text('Conversar com Rita Moraes'), findsOneWidget);
  });

  testWidgets('both signatures given, the contract is being finished', (
    tester,
  ) async {
    await pumpVan(
      tester,
      testVan(
        status: ContractStatus.awaitingSignatures,
        signature: const TestContractSignature(
          status: SignatureStatus.finishing,
        ),
      ),
    );

    expect(find.text('Assinaturas concluídas'), findsOneWidget);
  });

  testWidgets('a refused email leads to the registration and the support', (
    tester,
  ) async {
    await pumpVan(tester, testVanWithEmailProblem());

    expect(find.text('Confira seu e-mail'), findsOneWidget);
    await tapSteps(tester, ['Ver dados pessoais', 'Falar com o suporte']);
    expect(recorded.calls, ['personal data', 'support']);
  });

  testWidgets('a contract stopped by someone else only informs', (
    tester,
  ) async {
    await pumpVan(
      tester,
      testVan(
        status: ContractStatus.awaitingSignatures,
        document: ContractDocumentAvailability.failed,
        signature: const TestContractSignature(),
      ),
    );

    expect(find.text('Envio para assinatura pausado'), findsOneWidget);
    await tapSteps(tester, ['Ver contrato']);
    expect(recorded.calls, ['contract contract-of-link-1']);
  });

  testWidgets('a suspended van tells who is off the route', (tester) async {
    await pumpVan(tester, testVan(status: ContractStatus.suspended));
    expect(find.text('Transporte suspenso'), findsOneWidget);
    expect(
      find.text(
        'Ana e Pedro estão fora da rota. Combine a volta com Carlos Souza.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ligar'), findsOneWidget);

    await pumpVan(
      tester,
      testVan(
        status: ContractStatus.suspended,
        phone: null,
        passengers: [testPassenger('Ana')],
      ),
    );
    expect(
      find.text('Ana está fora da rota. Combine a volta com Carlos Souza.'),
      findsOneWidget,
    );
    expect(find.text('Ligar'), findsNothing);
  });

  testWidgets('a closed contract shows its last day and how to go on', (
    tester,
  ) async {
    await pumpVan(
      tester,
      testVan(
        status: ContractStatus.terminated,
        closedAt: DateTime(2026, 9, 21, 14),
      ),
    );

    expect(find.text('Contrato encerrado'), findsOneWidget);
    expect(find.text('Terminou em 21 de setembro.'), findsOneWidget);
    expect(find.text('SET'), findsOneWidget);
    expect(find.text('21'), findsOneWidget);
    await tapSteps(tester, ['Pedir novo orçamento', 'Buscar outra van']);
    expect(recorded.calls, ['driver driver-of-link-1', 'search']);
  });

  testWidgets('a signed van waits for the first trip without shortcuts', (
    tester,
  ) async {
    await pumpVan(
      tester,
      testVan(
        status: ContractStatus.signed,
        startsOn: DateTime(2027, 2),
        endsOn: DateTime(2027, 12, 17),
      ),
    );

    expect(find.text('Primeira viagem'), findsOneWidget);
    expect(find.text('Cancelar contrato'), findsOneWidget);
    for (final absent in [
      'Avisar falta',
      'Horários',
      'Ajustar parada',
      'Histórico',
      'Avaliar Carlos Souza',
    ]) {
      expect(find.text(absent), findsNothing);
    }
  });
}
