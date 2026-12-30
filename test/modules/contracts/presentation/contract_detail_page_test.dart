import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_read_only_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_detail_skeleton.dart';

import '../../../core/ui/localized_harness.dart';
import '../contract_page_fixtures.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockContractDetailCubit detail;
  late MockContractSigningCubit signing;
  late List<String> calls;

  final yourTurn = familyContract(signature: awaitingClient());

  setUpAll(() {
    registerFallbackValue(ContractSigningIssue.notSent);
    registerFallbackValue(TestContract());
  });

  setUp(() {
    detail = MockContractDetailCubit();
    signing = MockContractSigningCubit();
    calls = [];
    when(detail.load).thenAnswer((_) async {});
    when(detail.refresh).thenAnswer((_) async {});
    when(signing.requestSignature).thenAnswer((_) async {});
    when(() => signing.isClosed).thenReturn(false);
  });

  Future<void> pumpPage(
    WidgetTester tester,
    Widget page, {
    required ContractDetailState state,
    Stream<ContractDetailState> changes = const Stream.empty(),
    ContractSigningState signingState = const ContractSigningState(),
    Stream<ContractSigningState> signingChanges = const Stream.empty(),
    Size size = const Size(430, 3000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(detail, changes, initialState: state);
    whenListen(signing, signingChanges, initialState: signingState);
    await tester.pumpWidget(
      localizedHarness(
        MultiBlocProvider(
          providers: [
            BlocProvider<ContractDetailCubit>.value(value: detail),
            BlocProvider<ContractSigningCubit>.value(value: signing),
          ],
          child: page,
        ),
      ),
    );
    await tester.pump();
  }

  ContractDetailState readyWith(
    Contract contract, {
    ContractSigningPhase phase = ContractSigningPhase.none,
    bool isRefreshing = false,
  }) => ContractDetailState(
    status: ContractDetailStatus.ready,
    contract: contract,
    summary: TestContractSummary(),
    signingPhase: phase,
    isRefreshing: isRefreshing,
  );

  Future<void> pumpDetail(
    WidgetTester tester,
    Contract contract, {
    ContractSigningPhase phase = ContractSigningPhase.none,
    bool isRefreshing = false,
    Stream<ContractDetailState> changes = const Stream.empty(),
    ContractSigningState signingState = const ContractSigningState(),
    Stream<ContractSigningState> signingChanges = const Stream.empty(),
    ContractViewer viewer = ContractViewer.client,
    ContractRefusalOutcome? refusal,
    DateTime? now,
    Size size = const Size(430, 3000),
  }) {
    return pumpPage(
      tester,
      ContractDetailPage(
        viewer: viewer,
        clock: () => now ?? signingNow,
        onExit: (action, contract, _) =>
            calls.add('${action.name} ${contract.token}'),
        buildOtherProposals: (contract) =>
            Text('Propostas de ${contract.token}'),
        onRefuse: (_) async {
          calls.add('refuse');
          return refusal;
        },
      ),
      state: readyWith(contract, phase: phase, isRefreshing: isRefreshing),
      changes: changes,
      signingState: signingState,
      signingChanges: signingChanges,
      size: size,
    );
  }

  testWidgets('your turn: the parts of the page and where they lead', (
    tester,
  ) async {
    await pumpDetail(tester, yourTurn);

    expect(find.text('Sua vez de assinar'), findsOneWidget);
    expect(find.text('O prazo é sábado, 05/12, às 15:10.'), findsOneWidget);
    expect(find.text('Assinaturas'), findsOneWidget);
    expect(find.text('Resumo do contrato'), findsOneWidget);

    await tester.tap(find.byTooltip('Conversar'));
    await tester.tap(find.text('Ver parcelas'));
    await tester.tap(find.text('João Pedro Lima'));
    await tester.tap(find.text('Cláusulas em destaque'));
    await tester.tap(find.text('Contrato em PDF'));
    await tester.tap(find.text('Revisar e assinar'));

    expect(calls, [
      'talk c1',
      'seeInstallments c1',
      'seeOtherParty c1',
      'openClauses c1',
      'openPdf c1',
      'review c1',
    ]);
  });

  testWidgets('the driver does not open the client, but opens the student', (
    tester,
  ) async {
    await pumpDetail(tester, yourTurn, viewer: ContractViewer.driver);

    await tester.tap(find.text('Maria Oliveira'));
    expect(calls, isEmpty);

    await tester.tap(find.text('Pedro Oliveira'));
    await tester.pumpAndSettle();

    expect(find.text('Contrato com Maria Oliveira'), findsOneWidget);
    expect(find.text('Embarque'), findsOneWidget);
    expect(find.text('Rua das Flores, 123'), findsOneWidget);
    expect(find.text('Dias e trechos'), findsOneWidget);
  });

  testWidgets('a PDF being generated does not open', (tester) async {
    await pumpDetail(
      tester,
      familyContract(document: const TestContractDocumentInfo.pending()),
    );

    expect(find.text('Gerando'), findsOneWidget);
    await tester.tap(find.text('Contrato em PDF'));
    await tester.tap(find.text('Revisar e assinar'));

    expect(calls, isEmpty);
  });

  testWidgets('opening the signing again and refreshing stay in the page', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      yourTurn,
      phase: ContractSigningPhase.confirmMissing,
    );

    await tester.tap(find.text('Atualizar'));
    await tester.tap(find.text('Abrir a assinatura de novo'));

    verify(detail.refresh).called(1);
    verify(signing.requestSignature).called(1);
    expect(calls, isEmpty);
  });

  testWidgets('the page follows the contract when its document is ready', (
    tester,
  ) async {
    final changes = StreamController<ContractDetailState>();
    addTearDown(changes.close);
    await pumpDetail(
      tester,
      familyContract(document: const TestContractDocumentInfo.pending()),
      changes: changes.stream,
    );
    expect(find.text('Preparando o contrato'), findsOneWidget);

    changes.add(readyWith(yourTurn));
    await tester.pump();

    expect(find.text('Preparando o contrato'), findsNothing);
    await tester.tap(find.text('Revisar e assinar'));
    expect(calls, ['review c1']);
  });

  testWidgets('a blocked contract leads out of the problem or is refused', (
    tester,
  ) async {
    final blocked = familyContract(
      signature: sendFailed(SignatureSendFailureCode.invalidClientEmail),
    );
    final cancelled = familyContract(status: ContractStatus.cancelled);
    when(() => detail.showContract(any())).thenAnswer((_) async {});
    await pumpDetail(
      tester,
      blocked,
      refusal: ContractRefusalOutcome(
        ContractRefusalExit.refused,
        contract: cancelled,
      ),
    );

    expect(find.text('Seu e-mail não foi aceito'), findsOneWidget);
    await tester.tap(find.text('Contrato em PDF'));
    await tester.tap(find.text('Trocar e-mail'));
    await tester.tap(find.text('Falar com o suporte'));
    await tester.tap(find.text('Recusar contrato'));
    await tester.pumpAndSettle();

    expect(calls, [
      'openPdf c1',
      'openPersonalData c1',
      'talkToSupport c1',
      'refuse',
    ]);
    verify(() => detail.showContract(cancelled)).called(1);
  });

  testWidgets('refreshing a blocked contract spins and is not asked twice', (
    tester,
  ) async {
    final blocked = familyContract(
      signature: sendFailed(SignatureSendFailureCode.unknown),
    );
    await pumpDetail(tester, blocked, isRefreshing: true);

    final button = tester.widget<VanepPrimaryButton>(
      find.byType(VanepPrimaryButton),
    );
    expect(button.isLoading, isTrue);
    await tester.tap(find.byType(VanepPrimaryButton));

    verifyNever(detail.refresh);
  });

  testWidgets('the action on its way spins in its button', (tester) async {
    await pumpDetail(
      tester,
      yourTurn,
      phase: ContractSigningPhase.confirmMissing,
      signingState: const ContractSigningState(
        status: ContractSigningStatus.loading,
      ),
    );

    bool isBusy() => tester
        .widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton))
        .isLoading;
    expect(isBusy(), isTrue);
    expect(
      tester
          .widget<VanepSecondaryButton>(
            find.widgetWithText(VanepSecondaryButton, 'Atualizar'),
          )
          .isLoading,
      isFalse,
    );
  });

  testWidgets('a cancelled contract keeps its actions in the page', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      familyContract(
        status: ContractStatus.cancelled,
        signature: cancelledFor(ContractCancelReason.driverRefused),
      ),
    );

    expect(find.text('Contrato cancelado'), findsOneWidget);
    expect(find.text('Motorista indisponível'), findsOneWidget);
    expect(find.text('Este contrato não tem validade.'), findsOneWidget);

    await tester.tap(find.text('Buscar outro motorista'));
    await tester.tap(find.text('Falar com o suporte'));

    expect(calls, ['searchDriver c1', 'talkToSupport c1']);
  });

  testWidgets('only a refusal of the driver offers the other proposals', (
    tester,
  ) async {
    TestContract cancelled(ContractCancelReason reason) => familyContract(
      status: ContractStatus.cancelled,
      signature: cancelledFor(reason),
    );

    await pumpDetail(tester, cancelled(ContractCancelReason.driverRefused));
    expect(find.text('Propostas de c1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpDetail(tester, cancelled(ContractCancelReason.clientRefused));
    expect(find.text('Propostas de c1'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pumpDetail(
      tester,
      cancelled(ContractCancelReason.clientRefused),
      viewer: ContractViewer.driver,
    );
    expect(find.text('Propostas de c1'), findsNothing);
  });

  testWidgets('while it loads the page shows its shape', (tester) async {
    await pumpPage(
      tester,
      ContractDetailPage(
        viewer: ContractViewer.client,
        onExit: (_, _, _) {},
        onRefuse: (_) async => null,
      ),
      state: const ContractDetailState(status: ContractDetailStatus.loading),
    );

    expect(find.byType(ContractDetailSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a new contract closes with an X and opens the terms', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      familyContract(
        status: ContractStatus.signed,
        signature: signedSignature,
        vehicle: familyVan,
      ),
      now: DateTime(2027, 1, 20),
    );

    expect(find.byType(CloseButton), findsOneWidget);
    expect(find.text('Contrato'), findsNothing);
    expect(find.text('Primeira viagem'), findsOneWidget);
    expect(find.text('Faltam 12 dias'), findsOneWidget);

    await tester.tap(find.text('Ver a van'));
    await tester.tap(find.text('Ver contrato'));

    expect(calls, ['seeVan c1', 'seeContract c1']);
  });

  testWidgets('in force: the shortcuts, the installments and the cancel', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      familyContract(
        status: ContractStatus.active,
        signature: signedSignature,
        vehicle: familyVan,
        clientPhone: '61999990000',
      ),
      viewer: ContractViewer.driver,
      now: DateTime(2027, 4),
    );

    for (final label in [
      'Ver parcelas',
      'Conversar',
      'Ligar',
      'Pedir alteração',
      'Contrato em PDF',
      'Cancelar contrato',
    ]) {
      await tester.tap(find.text(label));
    }

    expect(calls, [
      'seeInstallments c1',
      'talk c1',
      'call c1',
      'requestChange c1',
      'openPdf c1',
      'cancel c1',
    ]);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpDetail(tester, yourTurn, size: const Size(360, 3000));

    expect(tester.takeException(), isNull);
  });

  testWidgets('pulling down reads the contract again', (tester) async {
    await pumpDetail(tester, yourTurn);

    // The indicator arms after a quarter of the tall test screen.
    await tester.fling(
      find.text('Resumo do contrato'),
      const Offset(0, 1500),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    verify(detail.refresh).called(1);
  });

  testWidgets('the background holds the reads of the screen', (tester) async {
    await pumpDetail(tester, yourTurn);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    verify(detail.pause).called(1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    verify(detail.resume).called(1);
  });

  testWidgets('a failure offers to try again', (tester) async {
    await pumpPage(
      tester,
      ContractDetailPage(
        viewer: ContractViewer.client,
        onExit: (_, _, _) {},
        onRefuse: (_) async => null,
      ),
      state: const ContractDetailState(status: ContractDetailStatus.failed),
    );

    expect(find.byType(VanepLoadFailedView), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));

    verify(detail.load).called(1);
  });

  testWidgets('read only has the terms and no actions', (tester) async {
    await pumpPage(
      tester,
      ContractReadOnlyPage(
        viewer: ContractViewer.client,
        onExit: (action, contract, _) =>
            calls.add('${action.name} ${contract.token}'),
      ),
      state: readyWith(
        familyContract(
          status: ContractStatus.signed,
          signature: signedSignature,
        ),
      ),
    );

    await tester.tap(find.text('Contrato assinado em PDF'));

    expect(calls, ['openPdf c1']);
    expect(find.byType(VanepPrimaryButton), findsNothing);
  });

  Future<void> openAndLose(WidgetTester tester, Widget page) async {
    final changes = StreamController<ContractDetailState>();
    addTearDown(changes.close);
    whenListen(
      signing,
      const Stream<ContractSigningState>.empty(),
      initialState: const ContractSigningState(),
    );
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MultiBlocProvider(
                    providers: [
                      BlocProvider<ContractDetailCubit>.value(value: detail),
                      BlocProvider<ContractSigningCubit>.value(value: signing),
                    ],
                    child: page,
                  ),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    whenListen(
      detail,
      changes.stream,
      initialState: const ContractDetailState(
        status: ContractDetailStatus.loading,
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    changes.add(
      const ContractDetailState(status: ContractDetailStatus.unavailable),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an unavailable contract says so and leaves', (tester) async {
    await openAndLose(
      tester,
      ContractDetailPage(
        viewer: ContractViewer.client,
        onExit: (_, _, _) {},
        onRefuse: (_) async => null,
      ),
    );

    expect(find.byType(ContractDetailPage), findsNothing);
    expect(find.text('Este contrato não está disponível.'), findsOneWidget);
  });

  testWidgets('the terms of an unavailable contract leave too', (tester) async {
    await openAndLose(
      tester,
      ContractReadOnlyPage(viewer: ContractViewer.client, onExit: (_, _, _) {}),
    );

    expect(find.byType(ContractReadOnlyPage), findsNothing);
    expect(find.text('Abrir'), findsOneWidget);
  });

  group('the answer of the signing', () {
    late StreamController<ContractSigningState> changes;

    setUp(() {
      changes = StreamController<ContractSigningState>();
      when(detail.startConfirming).thenReturn(null);
      when(() => detail.learnFromSigning(any())).thenReturn(null);
    });

    tearDown(() => changes.close());

    Future<void> answer(WidgetTester tester, ContractSigningState state) async {
      await pumpDetail(tester, yourTurn, signingChanges: changes.stream);
      changes.add(state);
      await tester.pumpAndSettle();
    }

    testWidgets('an opened signing starts confirming', (tester) async {
      await answer(
        tester,
        const ContractSigningState(status: ContractSigningStatus.opened),
      );

      verify(detail.startConfirming).called(1);
    });

    testWidgets('a changed contract is read again', (tester) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.contractChanged,
        ),
      );

      verify(detail.refresh).called(1);
    });

    testWidgets('already signed is read again, with the notice', (
      tester,
    ) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.alreadySigned,
        ),
      );

      verify(detail.refresh).called(1);
      expect(
        find.text(
          'Você já assinou este contrato. Estamos finalizando; a tela se '
          'atualiza sozinha.',
        ),
        findsOneWidget,
      );
    });

    for (final issue in [
      ContractSigningIssue.notSent,
      ContractSigningIssue.disabled,
    ]) {
      testWidgets('${issue.name} changes what the signature shows', (
        tester,
      ) async {
        await answer(
          tester,
          ContractSigningState(
            status: ContractSigningStatus.failed,
            issue: issue,
          ),
        );

        verify(() => detail.learnFromSigning(issue)).called(1);
      });
    }

    testWidgets('without connection, "Tentar" asks again', (tester) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.noConnection,
          attempt: 1,
        ),
      );

      await tester.tap(find.text('Tentar de novo'));
      verify(signing.requestSignature).called(1);
    });

    testWidgets('under the review, the detail leaves the errors to it', (
      tester,
    ) async {
      await pumpDetail(tester, yourTurn, signingChanges: changes.stream);
      final context = tester.element(find.byType(ContractDetailPage));
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Revisão')),
        ),
      );
      await tester.pumpAndSettle();

      changes.add(
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.unexpected,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a page that did not open says so', (tester) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.notOpened,
        ),
      );

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('refusing', () {
    setUp(() {
      when(() => detail.showContract(any())).thenAnswer((_) async {});
    });

    testWidgets('the contract of the back is shown without a read', (
      tester,
    ) async {
      final cancelled = familyContract(
        status: ContractStatus.cancelled,
        signature: cancelledFor(ContractCancelReason.clientRefused),
      );
      await pumpDetail(
        tester,
        yourTurn,
        refusal: ContractRefusalOutcome(
          ContractRefusalExit.refused,
          contract: cancelled,
        ),
      );

      await tester.tap(find.text('Recusar contrato'));
      await tester.pumpAndSettle();

      expect(calls, ['refuse']);
      verify(() => detail.showContract(cancelled)).called(1);
      verifyNever(detail.refresh);
    });

    for (final (exit, notice) in [
      (
        ContractRefusalExit.alreadySigned,
        'Você já assinou este contrato, então ele não pode mais ser recusado.',
      ),
      (
        ContractRefusalExit.notAwaiting,
        'Este contrato não aguarda mais assinatura. Atualizamos a tela.',
      ),
      (
        ContractRefusalExit.disabled,
        'A recusa pelo app não está disponível para este contrato.',
      ),
      (ContractRefusalExit.unavailable, null),
    ]) {
      testWidgets('${exit.name} reads the contract again', (tester) async {
        await pumpDetail(
          tester,
          yourTurn,
          refusal: ContractRefusalOutcome(exit),
        );

        await tester.tap(find.text('Recusar contrato'));
        await tester.pumpAndSettle();

        verify(detail.refresh).called(1);
        expect(
          find.byType(SnackBar),
          notice == null ? findsNothing : findsOneWidget,
        );
        if (notice != null) expect(find.text(notice), findsOneWidget);
      });
    }

    testWidgets('closing the sheet changes nothing', (tester) async {
      await pumpDetail(tester, yourTurn);

      await tester.tap(find.text('Recusar contrato'));
      await tester.pumpAndSettle();

      verifyNever(detail.refresh);
      verifyNever(() => detail.showContract(any()));
    });
  });
}
