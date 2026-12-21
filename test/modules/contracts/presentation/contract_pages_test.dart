import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_clauses_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockContractDetailCubit cubit;
  late MockContractSigningCubit signing;
  late List<String> calls;

  final contract = TestContract(
    token: 'c1',
    status: ContractStatus.awaitingSignatures,
    clientName: 'Maria Oliveira',
    driverName: 'João Pedro Lima',
    items: [
      TestContractItem(
        dependentName: 'Pedro Oliveira',
        schoolName: 'Colégio Delta',
        slots: roundTripSlotsOn(weekdaysMondayToFriday),
      ),
    ],
  );
  final summary = TestContractSummary(enrollmentFeeCents: 30000);

  setUp(() {
    cubit = MockContractDetailCubit();
    signing = MockContractSigningCubit();
    whenListen(
      signing,
      const Stream<ContractSigningState>.empty(),
      initialState: const ContractSigningState(),
    );
    calls = [];
    when(cubit.load).thenAnswer((_) async {});
    when(cubit.refresh).thenAnswer((_) async {});
  });

  ContractDetailState ready({Contract? with_}) => ContractDetailState(
    status: ContractDetailStatus.ready,
    contract: with_ ?? contract,
    summary: summary,
  );

  Future<void> pumpDetail(
    WidgetTester tester,
    ContractDetailState state, {
    Stream<ContractDetailState> changes = const Stream.empty(),
    ContractViewer viewer = ContractViewer.client,
  }) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(cubit, changes, initialState: state);
    await tester.pumpWidget(
      localizedHarness(
        MultiBlocProvider(
          providers: [
            BlocProvider<ContractDetailCubit>.value(value: cubit),
            BlocProvider<ContractSigningCubit>.value(value: signing),
          ],
          child: ContractDetailPage(
            viewer: viewer,
            actions: ContractDetailActions(
              onOpenClauses: (_) => calls.add('clauses'),
              onOpenPdf: (contract, _) => calls.add('pdf ${contract.token}'),
              onReview: (contract, _) => calls.add('review ${contract.token}'),
              onRefuse: (_) async {
                calls.add('refuse');
                return null;
              },
              onTalkToDriver: (contract) => calls.add('chat ${contract.token}'),
              onSeeVanStudents: (contract) =>
                  calls.add('van ${contract.token}'),
              onCancelledAction: (contract, action) =>
                  calls.add('${action.name} ${contract.token}'),
              onOpenReadOnlyContract: () => calls.add('read_only'),
              onOpenPersonalData: () => calls.add('personal_data'),
              onTalkToVanep: () => calls.add('support'),
              onOpenTodayRoute: () => calls.add('today route'),
              onRequestQuote: (contract) =>
                  calls.add('quote ${contract.token}'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows the summary, the pickup, the parties and the notes', (
    tester,
  ) async {
    await pumpDetail(tester, ready());

    expect(find.text('Contrato'), findsOneWidget);
    expect(find.text('Aguardando sua assinatura'), findsOneWidget);
    expect(find.text('Em seguida, o motorista assina.'), findsOneWidget);
    expect(find.text('Resumo do contrato'), findsOneWidget);
    expect(find.text('Master · QJK2D87'), findsOneWidget);
    expect(find.byIcon(Icons.draw_outlined), findsOneWidget);
    expect(find.text('Taxa de reserva'), findsOneWidget);
    expect(find.text('Aluno'), findsOneWidget);
    expect(find.text('Pedro Oliveira'), findsOneWidget);
    expect(find.text('Colégio Delta · tarde'), findsNothing);
    expect(find.text('Embarque'), findsNothing);
    expect(find.text('Partes'), findsOneWidget);
    expect(find.text('Maria Oliveira'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.byType(ContractPartyRow).first,
          matching: find.byType(VanepCard),
        ),
        matching: find.byType(Divider),
      ),
      findsOneWidget,
    );
    expect(find.text('Responsável'), findsOneWidget);
    expect(find.textContaining('CPF'), findsNothing);
    expect(find.text('Cláusulas em destaque'), findsOneWidget);
    expect(find.text('Contrato em PDF'), findsOneWidget);
    expect(
      find.text(
        'Alterações de escola, endereço ou dias exigem aditivo aceito pelas '
        'duas partes.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the rows and the footer lead to their screens', (tester) async {
    await pumpDetail(tester, ready());

    await tester.tap(find.text('Cláusulas em destaque'));
    await tester.tap(find.text('Contrato em PDF'));
    await tester.tap(find.text('Revisar e assinar'));
    await tester.pump();

    expect(calls, ['clauses', 'pdf c1', 'review c1']);
    // Without a signature, the contract is never refused in the app.
    expect(find.text('Recusar contrato'), findsNothing);
  });

  testWidgets('a contract without its summary opens without the clauses', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contract,
      ),
    );

    expect(find.text('Resumo do contrato'), findsOneWidget);
    expect(find.text('Master · QJK2D87'), findsNothing);
    expect(find.text('Cláusulas em destaque'), findsNothing);
    expect(find.text('Partes'), findsOneWidget);
  });

  testWidgets('a contract without its document has no PDF row', (tester) async {
    await pumpDetail(
      tester,
      ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          document: null,
        ),
      ),
    );

    expect(find.text('Contrato em PDF'), findsNothing);
    expect(find.text('Revisar e assinar'), findsNothing);
  });

  group('the term of the contract', () {
    final today = DateTime.now();
    final inForce = TestContract(
      token: 'c1',
      status: ContractStatus.active,
      startsOn: today.subtract(const Duration(days: 30)),
      endsOn: today.add(const Duration(days: 200)),
    );
    final ended = TestContract(
      token: 'c2',
      status: ContractStatus.ended,
      driverName: 'João Pedro Lima',
      startsOn: today.subtract(const Duration(days: 300)),
      endsOn: today.subtract(const Duration(days: 10)),
      items: const [TestContractItem(dependentName: 'Pedro Oliveira')],
    );

    testWidgets(
      'the client follows the route of today or talks to the driver',
      (tester) async {
        await pumpDetail(tester, ready(with_: inForce));

        expect(find.text('Em vigor'), findsOneWidget);
        expect(find.text('Revisar e assinar'), findsNothing);
        expect(find.text('Recusar contrato'), findsNothing);
        await tester.tap(find.text('Acompanhar a rota de hoje'));
        await tester.tap(find.text('Falar com o motorista'));

        expect(calls, ['today route', 'chat c1']);
      },
    );

    testWidgets('the driver sees the route of today', (tester) async {
      await pumpDetail(
        tester,
        ready(with_: inForce),
        viewer: ContractViewer.driver,
      );

      await tester.tap(find.text('Ver a rota de hoje'));

      expect(find.text('Falar com o motorista'), findsNothing);
      expect(calls, ['today route']);
    });

    testWidgets('after the end the client asks the same driver for a quote', (
      tester,
    ) async {
      await pumpDetail(tester, ready(with_: ended));

      expect(find.text('Contrato encerrado'), findsOneWidget);
      expect(
        find.text(
          'Pedro saiu da rota de João Pedro Lima. '
          'Horários disponíveis para um novo contrato.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Pedir novo orçamento'));

      expect(calls, ['quote c2']);
    });

    testWidgets('after the end the driver has no footer', (tester) async {
      await pumpDetail(
        tester,
        ready(with_: ended),
        viewer: ContractViewer.driver,
      );

      expect(
        find.text('Pedro saiu da rota e da lista de alunos da van.'),
        findsOneWidget,
      );
      expect(find.byType(VanepPrimaryButton), findsNothing);
    });
  });

  testWidgets('the driver waits for the PDF without the signature line', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      ready(
        with_: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          clientName: 'Maria Oliveira',
          driverName: 'João Pedro Lima',
          items: contract.items,
          document: const TestContractDocumentInfo.failed(),
        ),
      ),
      viewer: ContractViewer.driver,
    );

    expect(find.text('O documento ainda não está pronto'), findsOneWidget);
    expect(
      find.text(
        'O documento está com a equipe Vanep. Nada muda no que foi combinado.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<VanepNoticeBanner>(find.byType(VanepNoticeBanner)).tone,
      VanepNoticeTone.attention,
    );
    expect(find.text('Aguardando Maria assinar'), findsNothing);
    expect(find.byIcon(Icons.hourglass_top), findsNothing);
    expect(find.text('Indisponível no momento'), findsOneWidget);
    expect(find.text('Ler, baixar ou compartilhar'), findsNothing);
    expect(find.text('Documento indisponível'), findsNothing);

    await tester.tap(find.text('Contrato completo em PDF'));
    expect(calls, isEmpty);
  });

  testWidgets('the driver opens the student detail with the full pickup', (
    tester,
  ) async {
    await pumpDetail(tester, ready(), viewer: ContractViewer.driver);

    expect(find.text('Aguardando Maria assinar'), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_top), findsOneWidget);
    expect(find.byType(VanepNoticeBanner), findsOneWidget);
    expect(find.text('Aluno'), findsOneWidget);
    expect(find.text('Pedro Oliveira'), findsOneWidget);
    expect(find.text('Rua das Flores, 123'), findsNothing);
    expect(find.textContaining('endereço completo'), findsNothing);
    expect(find.text('Motorista · você'), findsOneWidget);
    expect(find.text('Contrato completo em PDF'), findsOneWidget);
    expect(find.text('Ler, baixar ou compartilhar'), findsNothing);
    expect(find.text('Revisar e assinar'), findsNothing);
    expect(find.text('Recusar contrato'), findsNothing);

    await tester.tap(find.text('Contrato completo em PDF'));
    expect(calls, ['pdf c1']);

    await tester.ensureVisible(find.text('Pedro Oliveira'));
    await tester.tap(find.text('Pedro Oliveira'));
    await tester.pumpAndSettle();

    expect(find.text('Contrato com Maria Oliveira'), findsOneWidget);
    expect(find.text('Embarque'), findsOneWidget);
    expect(find.text('Rua das Flores, 123'), findsOneWidget);
    expect(find.text('Jardins · São Paulo'), findsOneWidget);
    expect(find.text('Dias e trechos'), findsOneWidget);
  });

  group('the document of the contract', () {
    TestContract withDocument(ContractDocumentInfo document) => TestContract(
      token: 'c1',
      status: ContractStatus.awaitingSignatures,
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      items: contract.items,
      document: document,
    );

    testWidgets('while generating, a blue notice and a gray footer', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        ready(with_: withDocument(const TestContractDocumentInfo.pending())),
      );

      expect(find.text('Gerando o documento do contrato'), findsOneWidget);
      final notice = tester.widget<VanepNoticeBanner>(
        find.byType(VanepNoticeBanner),
      );
      expect(notice.tone, VanepNoticeTone.info);
      expect(find.text('Aguardando sua assinatura'), findsNothing);
      expect(find.text('Em seguida, o motorista assina.'), findsNothing);
      expect(find.text('Gerando…'), findsOneWidget);
      expect(find.text('Gerando documento…'), findsOneWidget);
      expect(find.text('Revisar e assinar'), findsNothing);
      expect(find.text('Recusar contrato'), findsNothing);

      await tester.tap(find.text('Contrato em PDF'));
      await tester.tap(find.text('Gerando documento…'));
      await tester.tap(find.text('Cláusulas em destaque'));
      expect(calls, ['clauses']);
    });

    testWidgets('a slow document refreshes from the notice', (tester) async {
      await pumpDetail(
        tester,
        ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: withDocument(const TestContractDocumentInfo.pending()),
          summary: summary,
          isDocumentSlow: true,
        ),
      );

      expect(find.text('Está demorando mais que o normal'), findsOneWidget);
      expect(find.text('Gerando documento…'), findsOneWidget);
      await tester.tap(find.text('Atualizar'));

      verify(cubit.refresh).called(1);
    });

    testWidgets('a failed document is a yellow notice, with no retry', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        ready(with_: withDocument(const TestContractDocumentInfo.failed())),
      );

      expect(find.text('O documento ainda não está pronto'), findsOneWidget);
      final notice = tester.widget<VanepNoticeBanner>(
        find.byType(VanepNoticeBanner),
      );
      expect(notice.tone, VanepNoticeTone.attention);
      expect(find.text('Indisponível no momento'), findsOneWidget);
      expect(find.text('Documento indisponível'), findsOneWidget);
      expect(find.text('Atualizar'), findsNothing);
      expect(find.text('Aguardando sua assinatura'), findsNothing);
    });

    testWidgets('once ready, the status and the actions come back', (
      tester,
    ) async {
      final changes = StreamController<ContractDetailState>();
      addTearDown(changes.close);
      await pumpDetail(
        tester,
        ready(with_: withDocument(const TestContractDocumentInfo.pending())),
        changes: changes.stream,
      );

      changes.add(ready(with_: withDocument(const TestContractDocumentInfo())));
      await tester.pump();

      expect(find.text('Gerando o documento do contrato'), findsNothing);
      expect(find.text('Aguardando sua assinatura'), findsOneWidget);
      expect(find.text('Revisar e assinar'), findsOneWidget);
    });

    testWidgets('pulling down reads the contract again', (tester) async {
      await pumpDetail(
        tester,
        ready(with_: withDocument(const TestContractDocumentInfo.pending())),
      );

      // The indicator arms after a quarter of the tall test screen.
      await tester.fling(
        find.text('Resumo do contrato'),
        const Offset(0, 1500),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      verify(cubit.refresh).called(1);
    });

    testWidgets('the background holds the reads of the screen', (tester) async {
      await pumpDetail(
        tester,
        ready(with_: withDocument(const TestContractDocumentInfo.pending())),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      verify(cubit.pause).called(1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      verify(cubit.resume).called(1);
    });
  });

  testWidgets('a failure offers to try both again', (tester) async {
    await pumpDetail(
      tester,
      const ContractDetailState(status: ContractDetailStatus.failed),
    );

    expect(find.byType(VanepErrorView), findsOneWidget);
    expect(find.text('Não foi possível abrir o contrato.'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));

    verify(cubit.load).called(1);
  });

  testWidgets('an unavailable contract says so and leaves', (tester) async {
    final changes = StreamController<ContractDetailState>();
    addTearDown(changes.close);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MultiBlocProvider(
                    providers: [
                      BlocProvider<ContractDetailCubit>.value(value: cubit),
                      BlocProvider<ContractSigningCubit>.value(value: signing),
                    ],
                    child: ContractDetailPage(
                      viewer: ContractViewer.client,
                      actions: ContractDetailActions(
                        onOpenClauses: (_) {},
                        onOpenPdf: (_, _) {},
                        onReview: (_, _) {},
                        onRefuse: (_) async => null,
                        onTalkToDriver: (_) {},
                        onSeeVanStudents: (_) {},
                        onCancelledAction: (_, _) {},
                        onOpenReadOnlyContract: () {},
                        onOpenPersonalData: () {},
                        onTalkToVanep: () {},
                        onOpenTodayRoute: () {},
                        onRequestQuote: (_) {},
                      ),
                    ),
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
      cubit,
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

    expect(find.byType(ContractDetailPage), findsNothing);
    expect(find.text('Este contrato não está disponível.'), findsOneWidget);
  });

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

  test('the actions keep the summary for the clauses page', () {
    ContractSummary? opened;
    final actions = ContractDetailActions(
      onOpenClauses: (summary) => opened = summary,
      onOpenPdf: (_, _) {},
      onReview: (_, _) {},
      onRefuse: (_) async => null,
      onTalkToDriver: (_) {},
      onSeeVanStudents: (_) {},
      onCancelledAction: (_, _) {},
      onOpenReadOnlyContract: () {},
      onOpenPersonalData: () {},
      onTalkToVanep: () {},
      onOpenTodayRoute: () {},
      onRequestQuote: (_) {},
    );

    actions.onOpenClauses(summary);

    expect(opened, summary);
  });
}
