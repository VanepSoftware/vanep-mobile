import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_proposals_tab.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../../core/ui/localized_harness.dart';
import '../../contracts/contracts_mocks.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const nbsp = '\u00a0';

void main() {
  late MockDriverNegotiationsCubit cubit;
  late MockContractsOverviewCubit contractsCubit;
  late List<String> opened;

  setUp(() {
    cubit = MockDriverNegotiationsCubit();
    contractsCubit = MockContractsOverviewCubit();
    opened = [];
    when(() => contractsCubit.loadOnce()).thenAnswer((_) async {});
    whenListen(
      contractsCubit,
      const Stream<ContractsOverviewState>.empty(),
      initialState: const ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
      ),
    );
    when(() => cubit.load()).thenAnswer((_) async {});
    when(() => cubit.loadMore()).thenAnswer((_) async {});
  });

  Future<void> pumpTab(
    WidgetTester tester,
    DriverNegotiationsState state,
  ) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      const Stream<DriverNegotiationsState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      localizedHarness(
        MultiBlocProvider(
          providers: [
            BlocProvider<DriverNegotiationsCubit>.value(value: cubit),
            BlocProvider<ContractsOverviewCubit>.value(value: contractsCubit),
          ],
          child: DriverProposalsTab(
            actions: DriverProposalsTabActions(
              onOpenRequest: (DriverServiceRequest request) async =>
                  opened.add('request ${request.token}'),
              onOpenProposal: (DriverServiceRequest request) async =>
                  opened.add('proposal ${request.token}'),
              onOpenContract: (token) async => opened.add('contract $token'),
              onOpenContractGroup: (group) async =>
                  opened.add('group ${group.name}'),
            ),
          ),
        ),
      ),
    );
  }

  DriverNegotiationsState readyWith(List<DriverServiceRequest> requests) {
    return DriverNegotiationsState(
      status: DriverNegotiationsStatus.ready,
      negotiations: driverNegotiationsOf(requests),
    );
  }

  testWidgets('shows the negotiations count and the two groups', (
    tester,
  ) async {
    await pumpTab(
      tester,
      readyWith([newRequestForSiblings, adjustmentRequest, awaitingRequest]),
    );

    expect(find.text('Negociações'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Pendentes'), findsOneWidget);
    expect(find.text('Aguardando resposta'), findsOneWidget);
  });

  testWidgets('a request for two siblings names the parent and both', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([newRequestForSiblings]));

    expect(find.text('Maria · Theo e Alice'), findsOneWidget);
    expect(find.text('Pedido novo'), findsOneWidget);
    expect(find.text('Expira em 2 dias'), findsOneWidget);
    expect(find.text('Colégio Delta, tarde'), findsOneWidget);
    expect(find.text('Embarque em Taguatinga'), findsOneWidget);
  });

  testWidgets('a requested adjustment shows no suggested value', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([adjustmentRequest]));

    expect(find.text('Ajuste solicitado'), findsOneWidget);
    expect(find.textContaining('R\$'), findsNothing);
  });

  testWidgets('an awaiting proposal shows its installments and validity', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([awaitingRequest]));

    expect(find.text('R\$${nbsp}340/mês · 12x'), findsOneWidget);
    expect(find.text('Expira em 5 dias'), findsOneWidget);
  });

  testWidgets('a proposal held by the driver is pending, asking to resend', (
    tester,
  ) async {
    await pumpTab(
      tester,
      readyWith([
        heldRequest(const [TestPendingCredential(DocumentType.criminalRecord)]),
      ]),
    );

    expect(find.text('Pendentes'), findsOneWidget);
    expect(find.text('Aguardando resposta'), findsNothing);
    expect(find.text('Certidão criminal · reenvie'), findsOneWidget);
  });

  testWidgets('a proposal waiting for Vanep says what is in review', (
    tester,
  ) async {
    await pumpTab(
      tester,
      readyWith([
        heldRequest(const [
          TestPendingCredential(DocumentType.vehicleInspection, inReview: true),
          TestPendingCredential(DocumentType.driverLicense, inReview: true),
        ]),
      ]),
    );

    expect(find.text('Aguardando resposta'), findsOneWidget);
    expect(find.text('Vistoria em análise +1'), findsOneWidget);
  });

  testWidgets('a new request opens the request, the others the proposal', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([newRequestForSiblings, awaitingRequest]));

    await tester.tap(find.text('Maria · Theo e Alice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paula · Theo'));
    await tester.pumpAndSettle();

    expect(opened, ['request request-new', 'proposal request-awaiting']);
    verify(() => cubit.load()).called(2);
  });

  testWidgets('without negotiations it explains where requests appear', (
    tester,
  ) async {
    await pumpTab(tester, readyWith(const []));

    expect(find.text('Nenhuma negociação aberta'), findsOneWidget);
  });

  testWidgets('the contracts segment shows the contracts overview', (
    tester,
  ) async {
    await pumpTab(
      tester,
      const DriverNegotiationsState(
        status: DriverNegotiationsStatus.ready,
        segment: DriverProposalsSegment.contracts,
      ),
    );

    expect(find.text('Nenhum contrato ainda'), findsOneWidget);
  });

  testWidgets('without contracts it leads to the negotiations', (tester) async {
    when(() => cubit.selectSegment(DriverProposalsSegment.negotiations))
        .thenReturn(null);
    await pumpTab(
      tester,
      const DriverNegotiationsState(
        status: DriverNegotiationsStatus.ready,
        segment: DriverProposalsSegment.contracts,
      ),
    );

    await tester.tap(find.text('Ver negociações'));

    verify(() => cubit.selectSegment(DriverProposalsSegment.negotiations))
        .called(1);
  });

  testWidgets('choosing contracts selects it and loads the contracts once', (
    tester,
  ) async {
    when(() => cubit.selectSegment(DriverProposalsSegment.contracts))
        .thenReturn(null);
    await pumpTab(tester, readyWith(const []));

    await tester.tap(find.text('Contratos'));

    verify(() => cubit.selectSegment(DriverProposalsSegment.contracts))
        .called(1);
    verify(() => contractsCubit.loadOnce()).called(1);
  });

  testWidgets('a failed load offers to try again', (tester) async {
    await pumpTab(
      tester,
      const DriverNegotiationsState(
        status: DriverNegotiationsStatus.loadFailed,
      ),
    );

    await tester.tap(find.text('Tentar novamente'));

    expect(
      find.text('Não foi possível carregar as negociações.'),
      findsOneWidget,
    );
    verify(() => cubit.load()).called(1);
  });

  testWidgets('lists closed withdrawn requests with reason and outcome', (
    tester,
  ) async {
    final closedWithProposal = TestDriverServiceRequest(
      token: 'request-elsewhere-proposal',
      status: ServiceRequestStatus.withdrawn,
      withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
      clientFirstName: 'Maria',
      currentProposal: TestProposalSummary(status: ProposalStatus.withdrawn),
    );
    await pumpTab(
      tester,
      DriverNegotiationsState(
        status: DriverNegotiationsStatus.ready,
        negotiations: DriverNegotiations(
          requests: const [],
          closed: [closedWithProposal, cancelledByFamilyRequest],
          totalCount: 0,
          loadedAt: DateTime(2026, 10, 2, 9),
        ),
      ),
    );

    expect(find.text('Encerradas'), findsOneWidget);
    expect(find.text('Contratou outro motorista'), findsOneWidget);
    expect(find.text('Encerrado'), findsOneWidget);
    expect(find.text('Pedido cancelado pela família'), findsOneWidget);
    expect(find.text('Cancelado'), findsOneWidget);

    await tester.tap(find.text('Contratou outro motorista'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pedido cancelado pela família'));
    await tester.pumpAndSettle();

    expect(opened, [
      'proposal request-elsewhere-proposal',
      'request request-cancelled',
    ]);
  });
}
