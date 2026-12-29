import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../../negotiations/negotiations_mocks.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';
import 'proposal_detail_harness.dart';

const nbsp = '\u00a0';

void main() {
  late MockProposalDetailCubit cubit;
  late List<String> calls;

  setUpAll(registerNegotiationFallbackValues);

  setUp(() {
    cubit = buildDetailCubitMock();
    calls = [];
  });

  Future<void> pumpRequest(
    WidgetTester tester,
    ClientServiceRequest request, {
    List<ClientServiceRequest> otherProposals = const [],
  }) {
    return pumpProposalDetail(
      tester,
      cubit: cubit,
      actions: recordedDetailActions(calls),
      state: ProposalDetailState(
        status: ProposalDetailStatus.ready,
        request: request,
        otherProposals: otherProposals,
      ),
    );
  }

  TestClientServiceRequest requestWith(
    ServiceRequestStatus status, {
    RequestDeclineReason? declineReason,
    String? declineNote,
    ServiceRequestWithdrawalReason? withdrawalReason,
    TestProposalSummary? currentProposal,
  }) {
    return TestClientServiceRequest(
      token: 'request-lucas',
      status: status,
      driverToken: 'driver-joao',
      driverName: 'João Lima',
      notes: 'Lucas sai às 11h30.',
      items: testRequestForLucas.items,
      declineReason: declineReason,
      declineNote: declineNote,
      withdrawalReason: withdrawalReason,
      currentProposal: currentProposal,
      createdAt: DateTime(2026, 10, 14, 9),
      updatedAt: DateTime(2026, 10, 15, 9),
      expiresAt: DateTime(2026, 10, 17, 14),
    );
  }

  group('waiting for the driver', () {
    final waiting = requestWith(ServiceRequestStatus.open);

    testWidgets('says until when and what comes next', (tester) async {
      await pumpRequest(tester, waiting);

      expect(find.text('Pedido'), findsOneWidget);
      expect(find.text('Para Lucas'), findsOneWidget);
      expect(find.text('Esperando João Lima responder'), findsOneWidget);
      expect(find.text('Ele tem até sábado, 17/10, às 14:00.'), findsOneWidget);
      expect(find.text('Próximos passos'), findsOneWidget);
      expect(find.text('Pedido enviado'), findsOneWidget);
      expect(find.text('14/10'), findsOneWidget);
      expect(find.text('Motorista responde'), findsOneWidget);
      expect(find.text('até 17/10'), findsOneWidget);
      expect(find.text('Você aceita ou pede ajuste'), findsOneWidget);
      expect(find.text('Contrato assinado'), findsOneWidget);
      expect(find.text('Seu pedido'), findsOneWidget);
      expect(find.text('Colégio Delta'), findsOneWidget);
      expect(find.text('Começa em 1º fev'), findsOneWidget);
      expect(find.text('Lucas sai às 11h30.'), findsOneWidget);
      expect(find.text('Histórico'), findsNothing);
    });

    testWidgets('a student opens the detail', (tester) async {
      await pumpRequest(tester, waiting);

      await tester.tap(find.text('Lucas Souza'));
      await tester.pumpAndSettle();

      expect(find.text('Pedido a João Lima'), findsOneWidget);
      expect(find.text('Taguatinga'), findsOneWidget);
      expect(find.text('Dias e trechos'), findsOneWidget);
    });

    testWidgets('looks for another driver', (tester) async {
      await pumpRequest(tester, waiting);

      await tester.tap(find.text('Buscar outro motorista'));

      expect(calls, ['search']);
    });

    testWidgets('cancels only after the person confirms', (tester) async {
      await pumpRequest(tester, waiting);

      await tester.tap(find.text('Cancelar pedido'));
      await tester.pumpAndSettle();
      verifyNever(cubit.cancelRequest);
      await tester.tap(find.text('Cancelar pedido').last);
      await tester.pumpAndSettle();

      verify(cubit.cancelRequest).called(1);
    });
  });

  testWidgets('a cancelled request can be asked again', (tester) async {
    await pumpRequest(tester, requestWith(ServiceRequestStatus.withdrawn));

    expect(find.text('Pedido cancelado'), findsOneWidget);
    expect(find.text('Você cancelou em 15/10.'), findsOneWidget);
    expect(find.text('Seu pedido'), findsOneWidget);
    expect(find.text('Cancelar pedido'), findsNothing);

    await tester.tap(find.text('Pedir de novo'));
    await tester.tap(find.text('Buscar outro motorista'));

    expect(calls, ['ask driver-joao', 'search']);
  });

  testWidgets('a contract with another driver closes the request', (
    tester,
  ) async {
    await pumpRequest(
      tester,
      requestWith(
        ServiceRequestStatus.withdrawn,
        withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
      ),
    );

    expect(find.text('Contrato assinado com outro motorista'), findsOneWidget);
    expect(find.text('Este pedido foi encerrado.'), findsOneWidget);
    expect(find.text('Histórico'), findsOneWidget);

    await tester.tap(find.text('Ver contrato'));

    expect(calls, ['contracts']);
  });

  group('declined by the driver', () {
    testWidgets('shows the reason, the message and the other proposals', (
      tester,
    ) async {
      await pumpRequest(
        tester,
        requestWith(
          ServiceRequestStatus.declined,
          declineReason: RequestDeclineReason.noSeats,
          declineNote: 'Fechei a turma da manhã.',
        ),
        otherProposals: [testProposalForSiblings],
      );

      expect(find.text('Pedido recusado'), findsOneWidget);
      expect(find.text('O motorista não possui vaga'), findsOneWidget);
      expect(find.text('“Fechei a turma da manhã.”'), findsOneWidget);
      expect(find.text('Você ainda tem 1 proposta'), findsOneWidget);
      expect(find.text('R\$${nbsp}300/mês · 12x'), findsOneWidget);
      expect(find.text('6 dias'), findsOneWidget);

      await tester.tap(find.text('Carlos Souza'));

      expect(calls, ['open request-carlos']);
    });

    testWidgets('without a message shows only the reason', (tester) async {
      await pumpRequest(
        tester,
        requestWith(
          ServiceRequestStatus.declined,
          declineReason: RequestDeclineReason.outOfRoute,
        ),
      );

      expect(find.text('Fica fora da rota do motorista'), findsOneWidget);
      expect(find.textContaining('Você ainda tem'), findsNothing);
    });
  });

  testWidgets('an unanswered request says when it ended', (tester) async {
    await pumpRequest(
      tester,
      requestWith(ServiceRequestStatus.expired),
      otherProposals: [testProposalForSiblings],
    );

    expect(find.text('Pedido expirado'), findsOneWidget);
    expect(find.text('O motorista não respondeu'), findsOneWidget);
    expect(find.text('O prazo terminou em 17/10, às 14:00.'), findsOneWidget);
    expect(find.text('Você ainda tem 1 proposta'), findsOneWidget);

    await tester.tap(find.text('Pedir de novo'));

    expect(calls, ['ask driver-joao']);
  });

  testWidgets('a request answered meanwhile leads to the proposal', (
    tester,
  ) async {
    await pumpRequest(
      tester,
      requestWith(
        ServiceRequestStatus.answered,
        currentProposal: TestProposalSummary(token: 'proposal-new'),
      ),
    );

    await tester.tap(find.text('Ver proposta'));

    verify(() => cubit.showVersion('proposal-new')).called(1);
  });
}
