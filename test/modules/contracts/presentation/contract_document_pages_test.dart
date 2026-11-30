import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/media/file_saver.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_pdf_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_review_page.dart';

import '../../../core/ui/localized_harness.dart';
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
    Future<void> pumpReview(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      whenListen(
        document,
        const Stream<ContractDocumentState>.empty(),
        initialState: readyState,
      );
      await tester.pumpWidget(
        localizedHarness(
          MultiBlocProvider(
            providers: [
              BlocProvider<ContractDocumentCubit>.value(value: document),
              BlocProvider<ContractReviewCubit>(
                create: (_) => ContractReviewCubit(),
              ),
            ],
            child: ContractReviewPage(
              caption: 'Pedro · João Pedro Lima',
              pagesBuilder: pages.build,
              actions: ContractReviewActions(
                onOpenClauses: () => calls.add('clauses'),
                onSign: () => calls.add('sign'),
              ),
            ),
          ),
        ),
      );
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
      expect(find.text('Pedro · João Pedro Lima'), findsOneWidget);
      expect(
        find.text('Leia o contrato até o fim para habilitar a assinatura.'),
        findsOneWidget,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
      expect(signButton(tester).onPressed, isNull);
    });

    testWidgets('after the last page, checking the box opens the signing', (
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
      await tester.tap(find.text('Assinar contrato'));

      expect(calls, ['sign']);
    });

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
      await tester.pumpWidget(
        localizedHarness(
          MultiBlocProvider(
            providers: [
              BlocProvider<ContractDocumentCubit>.value(value: document),
              BlocProvider<ContractReviewCubit>(
                create: (_) => ContractReviewCubit(),
              ),
            ],
            child: ContractReviewPage(
              caption: 'Pedro',
              pagesBuilder: pages.build,
              actions: ContractReviewActions(
                onOpenClauses: () {},
                onSign: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Abrindo o contrato…'), findsOneWidget);
      expect(find.byType(VanepPdfView), findsNothing);
    });
  });
}
