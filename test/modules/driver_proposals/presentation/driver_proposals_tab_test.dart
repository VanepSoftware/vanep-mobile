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
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../../core/ui/localized_harness.dart';
import '../../contracts/contracts_mocks.dart';
import '../../driver_van_central/driver_van_central_mocks.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const nbsp = '\u00a0';

void main() {
  late MockDriverNegotiationsCubit cubit;
  late MockContractsOverviewCubit contractsCubit;
  late MockVanCentralCubit vanCentralCubit;
  late List<String> opened;

  setUp(() {
    cubit = MockDriverNegotiationsCubit();
    contractsCubit = MockContractsOverviewCubit();
    vanCentralCubit = MockVanCentralCubit();
    whenListen(
      vanCentralCubit,
      const Stream<VanCentralState>.empty(),
      initialState: const VanCentralState(),
    );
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
            BlocProvider<VanCentralCubit>.value(value: vanCentralCubit),
          ],
          child: DriverProposalsTab(
            actions: DriverProposalsTabActions(
              onOpenNegotiation: (token) async => opened.add(token),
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

  testWidgets('a request for two siblings names both and who asked', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([newRequestForSiblings]));

    expect(find.text('Theo e Alice'), findsOneWidget);
    expect(find.text('Maria'), findsOneWidget);
    expect(find.text('Embarque em Taguatinga'), findsOneWidget);
    expect(find.textContaining('Início em'), findsOneWidget);
  });

  testWidgets('a request is new until the driver opens it', (tester) async {
    await pumpTab(tester, readyWith([newRequestForSiblings]));
    expect(find.text('Novo'), findsOneWidget);
    expect(find.text('Expira em 2 dias'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pumpTab(
      tester,
      readyWith([
        TestDriverServiceRequest(openedAt: DateTime.utc(2026, 10, 1, 12)),
      ]),
    );
    expect(find.text('Novo'), findsNothing);
    expect(find.text('Expira em 2 dias'), findsOneWidget);
  });

  testWidgets('a price adjustment says from which value to which', (
    tester,
  ) async {
    await pumpTab(
      tester,
      readyWith([
        TestDriverServiceRequest(
          status: ServiceRequestStatus.answered,
          currentProposal: TestProposalSummary(
            pendingAdjustments: [
              TestProposalAdjustment(
                createdAt: driverNow,
                suggestion: const PriceSuggestion(
                  installmentAmountCents: 30000,
                ),
              ),
            ],
          ),
        ),
      ]),
    );

    expect(
      find.text('Ajuste pedido: de R\$${nbsp}340 para R\$${nbsp}300'),
      findsOneWidget,
    );
  });

  testWidgets('an adjustment with only a message points to it', (tester) async {
    await pumpTab(
      tester,
      readyWith([
        TestDriverServiceRequest(
          status: ServiceRequestStatus.answered,
          currentProposal: TestProposalSummary(
            pendingAdjustments: [
              TestProposalAdjustment(
                createdAt: driverNow,
                suggestion: null,
                note: 'Dá para esperar 10 minutos?',
              ),
            ],
          ),
        ),
      ]),
    );

    expect(find.text('Ajuste pedido: veja a mensagem'), findsOneWidget);
  });

  testWidgets('an awaiting proposal is a line with the days left', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([awaitingRequest]));

    expect(find.text('Theo'), findsOneWidget);
    expect(find.text('Paula'), findsOneWidget);
    expect(find.text('5 dias'), findsOneWidget);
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

  testWidgets('a proposal waiting for Vanep is not pending', (tester) async {
    await pumpTab(
      tester,
      readyWith([
        heldRequest(const [
          TestPendingCredential(DocumentType.vehicleInspection, inReview: true),
        ]),
      ]),
    );

    expect(find.text('Pendentes'), findsNothing);
    expect(find.text('Aguardando resposta'), findsOneWidget);
  });

  testWidgets('any negotiation opens by its request and reloads after', (
    tester,
  ) async {
    await pumpTab(tester, readyWith([newRequestForSiblings, awaitingRequest]));

    await tester.tap(find.text('Theo e Alice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paula'));
    await tester.pumpAndSettle();

    expect(opened, ['request-new', 'request-awaiting']);
    verify(() => cubit.load()).called(2);
  });

  testWidgets('without negotiations it explains where requests come from', (
    tester,
  ) async {
    await pumpTab(tester, readyWith(const []));

    expect(find.text('Nenhum pedido ainda'), findsOneWidget);
    expect(
      find.text('As famílias da sua região encontram você na busca.'),
      findsOneWidget,
    );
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

    verify(() => cubit.load()).called(1);
  });

  testWidgets('the closed ones stay on their own page', (tester) async {
    await pumpTab(
      tester,
      DriverNegotiationsState(
        status: DriverNegotiationsStatus.ready,
        negotiations: DriverNegotiations(
          requests: const [],
          closed: [contractedElsewhereRequest, cancelledByFamilyRequest],
          closedCount: 2,
          totalCount: 0,
          loadedAt: driverNow,
        ),
      ),
    );

    expect(find.text('Bianca'), findsNothing);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.text('Encerradas'));
    await tester.pumpAndSettle();

    expect(find.text('Encerrado'), findsOneWidget);
    expect(find.text('Cancelado'), findsOneWidget);
    await tester.tap(find.text('Maria'));
    await tester.tap(find.text('Bianca'));
    expect(opened, ['request-elsewhere', 'request-cancelled']);
  });
}
