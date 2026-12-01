import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_accepted_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_clauses_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_pdf_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_review_page.dart';

import 'app_negotiation_routes_test.dart' show negotiationRouteHarness;
import 'modules/contracts/contracts_fixtures.dart';
import 'modules/client_proposals/client_proposals_fixtures.dart';
import 'modules/contracts/contracts_mocks.dart';
import 'modules/negotiations/negotiations_fixtures.dart';

void main() {
  late List<String> openedTokens;

  late MockContractDetailCubit cubit;

  setUp(() {
    openedTokens = [];
    cubit = MockContractDetailCubit();
    whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
        ),
        summary: TestContractSummary(),
      ),
    );
    when(cubit.load).thenAnswer((_) async {});
    when(cubit.refresh).thenAnswer((_) async {});
    getIt.registerFactoryParam<ContractDetailCubit, String, void>((token, _) {
      openedTokens.add(token);
      return cubit;
    });
  });

  tearDown(getIt.reset);

  void registerDocument(
    List<String> versions, {
    Stream<ContractDocumentState> changes = const Stream.empty(),
  }) {
    final document = MockContractDocumentCubit();
    whenListen(
      document,
      changes,
      initialState: const ContractDocumentState(
        status: ContractDocumentStatus.failed,
      ),
    );
    when(document.load).thenAnswer((_) async {});
    getIt
      ..registerFactoryParam<ContractDocumentCubit, String, String>((
        token,
        version,
      ) {
        versions.add('$token $version');
        return document;
      })
      ..registerFactory<ContractReviewCubit>(ContractReviewCubit.new);
  }

  Future<void> pumpClientContract(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.client,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openContract(context, 'c1'),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens the contract of the token for the client', (tester) async {
    await pumpClientContract(tester);

    expect(find.byType(ContractDetailPage), findsOneWidget);
    expect(openedTokens, ['c1']);
  });

  testWidgets('the highlighted clauses open their page', (tester) async {
    await pumpClientContract(tester);

    await tester.tap(find.text('Cláusulas em destaque'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractClausesPage), findsOneWidget);
  });

  testWidgets('refusing is coming soon and changes nothing', (tester) async {
    await pumpClientContract(tester);

    await tester.tap(find.text('Recusar contrato'));
    await tester.pumpAndSettle();

    expect(find.byType(VanepComingSoonPage), findsOneWidget);
  });

  group('"Proposta aceita" follows the contract PDF', () {
    ContractDetailState stateWith(ContractDocumentInfo document) {
      return ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
          document: document,
        ),
        summary: TestContractSummary(),
      );
    }

    final pending = stateWith(const TestContractDocumentInfo.pending());

    late List<MockContractDetailCubit> cubits;

    MockContractDetailCubit cubitWith(
      ContractDetailState initial, [
      Stream<ContractDetailState> changes = const Stream.empty(),
    ]) {
      final cubit = MockContractDetailCubit();
      whenListen(cubit, changes, initialState: initial);
      when(cubit.load).thenAnswer((_) async {});
      when(cubit.pause).thenReturn(null);
      when(cubit.resume).thenReturn(null);
      when(() => cubit.isClosed).thenReturn(false);
      return cubit;
    }

    setUp(() {
      cubits = [];
      getIt
        ..unregister<ContractDetailCubit>()
        ..registerFactoryParam<ContractDetailCubit, String, void>((token, _) {
          openedTokens.add(token);
          return cubits.removeAt(0);
        });
    });

    Future<void> pumpAccepted(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        negotiationRouteHarness(
          UserType.client,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openProposalAccepted(
                context,
                testProposalForSiblings,
                TestProposal(
                  status: ProposalStatus.accepted,
                  items: testVersion2.items,
                  contractToken: 'c1',
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('the document step moves on once the PDF is ready', (
      tester,
    ) async {
      final ready = stateWith(const TestContractDocumentInfo());
      cubits.add(cubitWith(pending, Stream.value(ready)));

      await pumpAccepted(tester);

      expect(openedTokens, ['c1']);
      expect(find.text('Pronto'), findsOneWidget);
      expect(find.text('Gerando'), findsNothing);
      expect(
        find.text('Seu contrato está pronto para revisar e assinar.'),
        findsOneWidget,
      );
    });

    testWidgets('a pending PDF keeps the step generating', (tester) async {
      cubits.add(cubitWith(pending));

      await pumpAccepted(tester);

      expect(find.text('Gerando'), findsOneWidget);
    });

    testWidgets('the page waits while the contract detail is on top', (
      tester,
    ) async {
      final accepted = cubitWith(pending);
      cubits.addAll([accepted, cubitWith(pending)]);
      await pumpAccepted(tester);

      await tester.tap(find.text('Ver contrato'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      verify(accepted.pause).called(1);
      verifyNever(accepted.resume);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      verify(accepted.resume).called(1);
      expect(find.byType(ProposalAcceptedPage), findsOneWidget);
    });

    test('each state of the contract is a step of the page', () {
      ContractDetailState slow(ContractDocumentInfo document) {
        final state = stateWith(document);
        return ContractDetailState(
          status: state.status,
          contract: state.contract,
          summary: state.summary,
          isDocumentSlow: true,
        );
      }

      expect(
        acceptedDocumentStepOf(const ContractDetailState()),
        AcceptedDocumentStep.generating,
      );
      expect(
        acceptedDocumentStepOf(
          const ContractDetailState(status: ContractDetailStatus.loading),
        ),
        AcceptedDocumentStep.generating,
      );
      expect(acceptedDocumentStepOf(pending), AcceptedDocumentStep.generating);
      expect(
        acceptedDocumentStepOf(slow(const TestContractDocumentInfo.pending())),
        AcceptedDocumentStep.slow,
      );
      expect(
        acceptedDocumentStepOf(stateWith(const TestContractDocumentInfo())),
        AcceptedDocumentStep.ready,
      );
      expect(
        acceptedDocumentStepOf(
          stateWith(const TestContractDocumentInfo.failed()),
        ),
        AcceptedDocumentStep.unavailable,
      );
      expect(
        acceptedDocumentStepOf(
          const ContractDetailState(status: ContractDetailStatus.failed),
        ),
        AcceptedDocumentStep.slow,
      );
    });
  });

  testWidgets('the contract PDF opens its viewer for the version', (
    tester,
  ) async {
    final versions = <String>[];
    registerDocument(versions);
    await pumpClientContract(tester);

    await tester.tap(find.text('Contrato em PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractPdfPage), findsOneWidget);
    expect(versions, ['c1 abc']);
  });

  testWidgets('a PDF that is not ready reads the contract again', (
    tester,
  ) async {
    registerDocument(
      [],
      changes: Stream.value(
        const ContractDocumentState(status: ContractDocumentStatus.notReady),
      ),
    );
    await pumpClientContract(tester);

    await tester.tap(find.text('Contrato em PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractPdfPage), findsNothing);
    verify(cubit.refresh).called(1);
  });

  testWidgets('review and sign opens the review of the contract', (
    tester,
  ) async {
    final versions = <String>[];
    registerDocument(versions);
    await pumpClientContract(tester);

    await tester.tap(find.text('Revisar e assinar'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractReviewPage), findsOneWidget);
    expect(versions, ['c1 abc']);
  });

  testWidgets('the driver opens the same page without the client actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.driver,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                openContract(context, 'c1', viewer: ContractViewer.driver),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractDetailPage), findsOneWidget);
    expect(find.text('Motorista · você'), findsOneWidget);
    expect(find.text('Revisar e assinar'), findsNothing);
  });
}
