import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/media/file_saver.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_pdf_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_review_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

const pdf = ContractPdf(
  path: '/cache/c1/contrato.pdf',
  fileName: 'contrato.pdf',
);

const readyState = ContractDocumentState(
  status: ContractDocumentStatus.ready,
  pdf: pdf,
);

class FakePages {
  void Function(int pageCount)? ready;
  ValueChanged<int>? pageChanged;

  Widget build(
    BuildContext context, {
    required String path,
    required void Function(int pageCount) onReady,
    required ValueChanged<int> onPageChanged,
    required VoidCallback onError,
  }) {
    ready = onReady;
    pageChanged = onPageChanged;
    return const SizedBox.expand(key: Key('pdf-pages'));
  }
}

void main() {
  late MockContractDocumentCubit document;
  late FakePages pages;
  late List<String> calls;

  setUp(() {
    document = MockContractDocumentCubit();
    pages = FakePages();
    calls = [];
    when(document.load).thenAnswer((_) async {});
  });

  Future<void> pumpPdf(WidgetTester tester, ContractDocumentState state) async {
    whenListen(
      document,
      const Stream<ContractDocumentState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<ContractDocumentCubit>.value(
          value: document,
          child: ContractPdfPage(
            pagesBuilder: pages.build,
            actions: ContractPdfActions(
              onShare: (pdf) async {
                calls.add('share ${pdf.fileName}');
                return true;
              },
              onSave: (pdf) async {
                calls.add('save ${pdf.fileName}');
                return FileSaveOutcome.saved;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('the PDF viewer', () {
    testWidgets('a PDF that is not ready closes back to the contract', (
      tester,
    ) async {
      final changes = StreamController<ContractDocumentState>();
      addTearDown(changes.close);
      whenListen(
        document,
        changes.stream,
        initialState: const ContractDocumentState(
          status: ContractDocumentStatus.loading,
        ),
      );
      ContractDocumentExit? exit;
      await tester.pumpWidget(
        localizedHarness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                exit = await Navigator.of(context).push<ContractDocumentExit>(
                  MaterialPageRoute(
                    builder: (_) => BlocProvider<ContractDocumentCubit>.value(
                      value: document,
                      child: ContractPdfPage(
                        pagesBuilder: pages.build,
                        actions: ContractPdfActions(
                          onShare: (_) async => true,
                          onSave: (_) async => FileSaveOutcome.saved,
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      changes.add(
        const ContractDocumentState(status: ContractDocumentStatus.notReady),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(ContractPdfPage), findsNothing);
      expect(exit, ContractDocumentExit.notReady);
      expect(find.text('Não foi possível abrir o contrato'), findsNothing);
    });

    testWidgets('says it is opening while it downloads', (tester) async {
      await pumpPdf(
        tester,
        const ContractDocumentState(status: ContractDocumentStatus.loading),
      );

      expect(find.text('Contrato'), findsOneWidget);
      expect(find.text('Abrindo o contrato…'), findsOneWidget);
      expect(find.text('Compartilhar'), findsNothing);
    });

    testWidgets('a failure explains and tries again, without actions', (
      tester,
    ) async {
      await pumpPdf(
        tester,
        const ContractDocumentState(status: ContractDocumentStatus.failed),
      );

      expect(find.text('Não foi possível abrir o contrato'), findsOneWidget);
      expect(find.text('Confira sua conexão e tente de novo.'), findsOneWidget);
      expect(find.text('Compartilhar'), findsNothing);
      expect(find.text('Baixar'), findsNothing);
      await tester.tap(find.text('Tentar de novo'));

      verify(document.load).called(1);
    });

    testWidgets('ready shows the file name, the PDF, share and download', (
      tester,
    ) async {
      await pumpPdf(tester, readyState);

      expect(find.text('contrato.pdf'), findsOneWidget);
      expect(find.byKey(const Key('pdf-pages')), findsOneWidget);
      await tester.tap(find.text('Compartilhar'));
      await tester.pump();
      await tester.tap(find.text('Baixar'));
      await tester.pump();

      expect(calls, ['share contrato.pdf', 'save contrato.pdf']);
      expect(find.text('Contrato salvo.'), findsOneWidget);
    });
  });

  group('the review', () {
    late MockContractDetailCubit detail;
    late MockContractSigningCubit signing;

    void signingIn(
      ContractSigningState state, [
      Stream<ContractSigningState> changes = const Stream.empty(),
    ]) {
      whenListen(signing, changes, initialState: state);
    }

    void detailIn(
      ContractSigningPhase phase, {
      Contract? contract,
      Stream<ContractDetailState> changes = const Stream.empty(),
    }) {
      whenListen(
        detail,
        changes,
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: contract,
          signingPhase: phase,
        ),
      );
    }

    setUp(() {
      detail = MockContractDetailCubit();
      signing = MockContractSigningCubit();
      when(detail.refresh).thenAnswer((_) async {});
      when(signing.requestSignature).thenAnswer((_) async {});
      when(() => signing.isClosed).thenReturn(false);
      detailIn(ContractSigningPhase.none);
      signingIn(const ContractSigningState());
    });

    Widget review({
      ContractViewer viewer = ContractViewer.client,
      VoidCallback? onOpenClauses,
    }) {
      return MultiBlocProvider(
        providers: [
          BlocProvider<ContractDetailCubit>.value(value: detail),
          BlocProvider<ContractSigningCubit>.value(value: signing),
          BlocProvider<ContractDocumentCubit>.value(value: document),
          BlocProvider<ContractReviewCubit>(
            create: (_) => ContractReviewCubit(),
          ),
        ],
        child: ContractReviewPage(
          viewer: viewer,
          pagesBuilder: pages.build,
          actions: ContractReviewActions(
            onOpenClauses: onOpenClauses ?? () => calls.add('clauses'),
          ),
        ),
      );
    }

    Future<void> pumpReview(
      WidgetTester tester, {
      ContractViewer viewer = ContractViewer.client,
    }) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      whenListen(
        document,
        const Stream<ContractDocumentState>.empty(),
        initialState: readyState,
      );
      await tester.pumpWidget(localizedHarness(review(viewer: viewer)));
      await tester.pump();
    }

    Future<void> readAndAgree(WidgetTester tester) async {
      pages.ready!(5);
      pages.pageChanged!(5);
      await tester.pump();
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
    }

    VanepPrimaryButton signButton(WidgetTester tester) =>
        tester.widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton));

    testWidgets('the box is off with the hint until the last page', (
      tester,
    ) async {
      await pumpReview(tester);
      pages.ready!(5);
      await tester.pump();

      expect(find.text('Revisar contrato'), findsOneWidget);
      expect(
        find.text('Leia o contrato até o fim para habilitar a assinatura.'),
        findsOneWidget,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
      expect(signButton(tester).onPressed, isNull);
    });

    testWidgets('after the last page, checking the box asks for the link', (
      tester,
    ) async {
      await pumpReview(tester);
      pages.ready!(5);
      pages.pageChanged!(5);
      pages.pageChanged!(2);
      await tester.pump();

      expect(
        find.text('Leia o contrato até o fim para habilitar a assinatura.'),
        findsNothing,
      );
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Assinar'));

      verify(signing.requestSignature).called(1);
    });

    testWidgets('the line of the signing service waits for the agreement', (
      tester,
    ) async {
      const serviceNote =
          'Abrimos um serviço seguro de assinatura eletrônica. Lá, confirme '
          'seus dados, assine e feche a página para voltar ao app.';
      await pumpReview(tester);

      expect(find.text(serviceNote), findsNothing);
      expect(find.byIcon(Icons.verified_user_outlined), findsNothing);
      expect(find.byIcon(Icons.draw_outlined), findsOneWidget);

      await readAndAgree(tester);

      expect(find.byIcon(Icons.verified_user_outlined), findsOneWidget);
      expect(find.text(serviceNote), findsOneWidget);
    });

    testWidgets('the button spins while the link is asked for', (tester) async {
      signingIn(
        const ContractSigningState(status: ContractSigningStatus.loading),
      );
      await pumpReview(tester);

      expect(signButton(tester).isLoading, isTrue);
    });

    testWidgets('preparing waits, with the button off', (tester) async {
      detailIn(ContractSigningPhase.preparing);
      await pumpReview(tester);
      await readAndAgree(tester);

      expect(find.text('Preparando a assinatura'), findsOneWidget);
      expect(
        find.text(
          'O contrato acabou de ser gerado. A assinatura será liberada em '
          'instantes, nesta mesma tela.',
        ),
        findsOneWidget,
      );
      expect(find.text('Preparando a assinatura…'), findsOneWidget);
      expect(signButton(tester).onPressed, isNull);
    });

    testWidgets('a slow preparing offers "Atualizar"', (tester) async {
      detailIn(ContractSigningPhase.preparingSlow);
      await pumpReview(tester);

      await tester.tap(find.text('Atualizar'));

      verify(detail.refresh).called(1);
    });

    for (final (label, nextState) in [
      (
        'signingUnavailable',
        const ContractDetailState(
          status: ContractDetailStatus.ready,
          signingPhase: ContractSigningPhase.signingUnavailable,
        ),
      ),
      (
        'sendFailed',
        ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: TestContract(
            signature: const TestContractSignature(
              status: SignatureStatus.sendFailed,
            ),
          ),
        ),
      ),
    ]) {
      testWidgets(
        'closes back to the detail when the contract becomes $label',
        (tester) async {
          final detailChanges = StreamController<ContractDetailState>();
          addTearDown(detailChanges.close);
          detailIn(
            ContractSigningPhase.preparing,
            changes: detailChanges.stream,
          );
          whenListen(
            document,
            const Stream<ContractDocumentState>.empty(),
            initialState: readyState,
          );
          Object? result;
          await tester.pumpWidget(
            localizedHarness(
              Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      result = await Navigator.of(context).push<Object>(
                        MaterialPageRoute(builder: (_) => review()),
                      );
                    },
                    child: const Text('Abrir'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Abrir'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          detailChanges.add(nextState);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(ContractReviewPage), findsNothing);
          expect(result, ContractReviewExit.contractChanged);
        },
      );
    }

    testWidgets('without connection, "Tentar" asks again and the box stays', (
      tester,
    ) async {
      final changes = StreamController<ContractSigningState>();
      addTearDown(changes.close);
      signingIn(const ContractSigningState(), changes.stream);
      await pumpReview(tester);
      await readAndAgree(tester);

      changes.add(
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.noConnection,
          attempt: 1,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Sem conexão. Confira a internet e toque em Assinar de novo.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
      await tester.tap(find.text('Tentar de novo'));
      verify(signing.requestSignature).called(1);
    });

    for (final (state, exit) in <(ContractSigningState, ContractReviewExit)>[
      (
        const ContractSigningState(status: ContractSigningStatus.opened),
        ContractReviewExit.signingOpened,
      ),
      (
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.contractChanged,
        ),
        ContractReviewExit.contractChanged,
      ),
      (
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.alreadySigned,
        ),
        ContractReviewExit.alreadySigned,
      ),
    ]) {
      testWidgets('closes with ${exit.name}', (tester) async {
        final changes = StreamController<ContractSigningState>();
        addTearDown(changes.close);
        signingIn(const ContractSigningState(), changes.stream);
        whenListen(
          document,
          const Stream<ContractDocumentState>.empty(),
          initialState: readyState,
        );
        Object? result;
        await tester.pumpWidget(
          localizedHarness(
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await Navigator.of(
                      context,
                    ).push<Object>(MaterialPageRoute(builder: (_) => review()));
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();

        changes.add(state);
        await tester.pumpAndSettle();

        expect(find.byType(ContractReviewPage), findsNothing);
        expect(result, exit);
      });
    }

    testWidgets('closes itself even with the clauses on top', (tester) async {
      final changes = StreamController<ContractSigningState>();
      addTearDown(changes.close);
      signingIn(const ContractSigningState(), changes.stream);
      whenListen(
        document,
        const Stream<ContractDocumentState>.empty(),
        initialState: readyState,
      );
      late BuildContext reviewContext;
      await tester.pumpWidget(
        localizedHarness(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<Object>(
                  MaterialPageRoute(
                    builder: (_) => Builder(
                      builder: (inner) {
                        reviewContext = inner;
                        return review();
                      },
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      Navigator.of(
        reviewContext,
      ).push(MaterialPageRoute<void>(builder: (_) => const Text('Cláusulas')));
      await tester.pumpAndSettle();

      changes.add(
        const ContractSigningState(status: ContractSigningStatus.opened),
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(ContractReviewPage, skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Cláusulas'), findsOneWidget);
    });

    testWidgets('asking again hides the notice of the last try', (
      tester,
    ) async {
      final changes = StreamController<ContractSigningState>();
      addTearDown(changes.close);
      signingIn(const ContractSigningState(), changes.stream);
      await pumpReview(tester);
      changes.add(
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.noConnection,
          attempt: 1,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);

      changes.add(
        const ContractSigningState(
          status: ContractSigningStatus.loading,
          attempt: 2,
        ),
      );
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(SnackBar), findsNothing);
    });

    for (final issue in [
      ContractSigningIssue.notOpened,
      ContractSigningIssue.unexpected,
      ContractSigningIssue.notSent,
    ]) {
      testWidgets('${issue.name} keeps the review open', (tester) async {
        final changes = StreamController<ContractSigningState>();
        addTearDown(changes.close);
        signingIn(const ContractSigningState(), changes.stream);
        await pumpReview(tester);

        changes.add(
          ContractSigningState(
            status: ContractSigningStatus.failed,
            issue: issue,
          ),
        );
        await tester.pump();

        expect(find.byType(ContractReviewPage), findsOneWidget);
      });
    }

    testWidgets('the highlighted clauses words open the clauses', (
      tester,
    ) async {
      await pumpReview(tester);

      await tester.tapOnText(
        find.textRange.ofSubstring('cláusulas em destaque'),
      );
      await tester.pump();

      expect(calls, ['clauses']);
    });

    testWidgets('the review also shows the download states', (tester) async {
      whenListen(
        document,
        const Stream<ContractDocumentState>.empty(),
        initialState: const ContractDocumentState(
          status: ContractDocumentStatus.loading,
        ),
      );
      await tester.pumpWidget(localizedHarness(review(onOpenClauses: () {})));
      await tester.pump();

      expect(find.text('Abrindo o contrato…'), findsOneWidget);
      expect(find.byType(VanepPdfView), findsNothing);
    });
  });
}
