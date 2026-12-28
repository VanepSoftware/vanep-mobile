import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_outcome_header.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

const pedro = TestContractItem(
  dependentName: 'Pedro Oliveira',
  schoolName: 'Colégio Delta',
);

void main() {
  late MockContractDetailCubit detail;
  late MockContractSigningCubit signing;
  late List<String> calls;
  ContractRefusalOutcome? refusalOutcome;

  setUpAll(() {
    registerFallbackValue(TestContract());
  });

  setUp(() {
    detail = MockContractDetailCubit();
    signing = MockContractSigningCubit();
    calls = [];
    refusalOutcome = null;
    when(detail.load).thenAnswer((_) async {});
    when(detail.refresh).thenAnswer((_) async {});
    when(() => detail.showContract(any())).thenAnswer((_) async {});
    when(() => signing.isClosed).thenReturn(false);
  });

  Contract blockedContract({
    SignatureStatus signatureStatus = SignatureStatus.sendFailed,
    SignatureSendFailureCode? sendFailureCode,
    ContractDocumentInfo? document = const TestContractDocumentInfo(),
  }) {
    return TestContract(
      token: 'c1',
      status: ContractStatus.awaitingSignatures,
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      driverToken: 'driver-1',
      items: const [pedro],
      createdAt: DateTime(2026, 12, 5, 14, 20),
      document: document,
      signature: TestContractSignature(
        status: signatureStatus,
        sendFailureCode: sendFailureCode,
      ),
    );
  }

  Future<void> pumpBlocked(
    WidgetTester tester,
    Contract contract, {
    ContractViewer viewer = ContractViewer.client,
    ContractSigningPhase signingPhase = ContractSigningPhase.none,
    bool isRefreshing = false,
  }) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      detail,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contract,
        summary: TestContractSummary(),
        signingPhase: signingPhase,
        isRefreshing: isRefreshing,
      ),
    );
    whenListen(
      signing,
      const Stream<ContractSigningState>.empty(),
      initialState: const ContractSigningState(),
    );
    await tester.pumpWidget(
      localizedHarness(
        MultiBlocProvider(
          providers: [
            BlocProvider<ContractDetailCubit>.value(value: detail),
            BlocProvider<ContractSigningCubit>.value(value: signing),
          ],
          child: ContractDetailPage(
            viewer: viewer,
            actions: ContractDetailActions(
              onOpenClauses: (_) => calls.add('clauses'),
              onOpenPdf: (_, signedVersion) =>
                  calls.add('pdf ${signedVersion ?? 'original'}'),
              onReview: (_, _) => calls.add('review'),
              onRefuse: (_) async {
                calls.add('refuse');
                return refusalOutcome;
              },
              onTalkToDriver: (_) => calls.add('chat'),
              onSeeVanStudents: (_) => calls.add('van'),
              onCancelledAction: (_, _) {},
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

  testWidgets(
    'your email invalid: shows guidance, personal data, support, view contract and refuse',
    (tester) async {
      await pumpBlocked(
        tester,
        blockedContract(
          sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
        ),
      );

      expect(find.byType(CloseButton), findsOneWidget);
      final header = tester.widget<VanepOutcomeHeader>(
        find.byType(VanepOutcomeHeader),
      );
      expect(header.tone, VanepOutcomeTone.warning);
      expect(header.title, 'Não foi possível enviar para assinatura');
      expect(
        find.text(
          'O e-mail usado no envio deste contrato não é aceito para assinar '
          'contratos na Vanep. Confira ou atualize em Dados pessoais e fale '
          'com o suporte para reenviar.',
        ),
        findsOneWidget,
      );
      expect(find.text('Resumo do contrato'), findsNothing);
      expect(find.text('Ver contrato'), findsOneWidget);
      expect(find.text('Recusar contrato'), findsOneWidget);
      expect(
        find.widgetWithText(VanepPrimaryButton, 'Ver dados pessoais'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(VanepSecondaryButton, 'Suporte Vanep'),
        findsOneWidget,
      );

      await tester.tap(find.text('Ver contrato'));
      await tester.tap(find.text('Ver dados pessoais'));
      await tester.tap(find.text('Suporte Vanep'));
      await tester.tap(find.text('Recusar contrato'));
      await tester.pump();

      expect(calls, ['read_only', 'personal_data', 'support', 'refuse']);
    },
  );

  testWidgets(
    'refusing from a blocked screen forwards the refused contract to the cubit',
    (tester) async {
      final refused = TestContract(
        token: 'c1',
        status: ContractStatus.cancelled,
        items: const [pedro],
        signature: const TestContractSignature(
          status: SignatureStatus.cancelled,
          cancelReason: ContractCancelReason.clientRefused,
        ),
      );
      refusalOutcome = ContractRefusalOutcome(
        ContractRefusalExit.refused,
        contract: refused,
      );
      await pumpBlocked(
        tester,
        blockedContract(
          sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
        ),
      );

      await tester.tap(find.text('Recusar contrato'));
      await tester.pump();

      verify(() => detail.showContract(refused)).called(1);
    },
  );

  testWidgets(
    'other party pending: no personal data button, refresh and support',
    (tester) async {
      await pumpBlocked(
        tester,
        blockedContract(
          sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
        ),
        viewer: ContractViewer.driver,
      );

      expect(find.text('Envio para assinatura pausado'), findsOneWidget);
      expect(find.text('Aguarde a liberação da assinatura'), findsOneWidget);
      expect(find.text('Ver dados pessoais'), findsNothing);
      expect(find.text('Ver contrato'), findsOneWidget);
      expect(find.text('Recusar contrato'), findsOneWidget);

      await tester.tap(find.text('Atualizar status'));
      await tester.tap(find.text('Suporte Vanep'));
      await tester.pump();

      verify(detail.refresh).called(1);
      expect(calls, ['support']);
    },
  );

  testWidgets(
    'sendFailedTechnical: shows Vanep notified banner and party signature order',
    (tester) async {
      await pumpBlocked(
        tester,
        blockedContract(),
        viewer: ContractViewer.driver,
      );

      expect(
        find.text('Não foi possível enviar para assinatura'),
        findsOneWidget,
      );
      expect(find.text('A equipe Vanep já foi avisada'), findsOneWidget);
      expect(find.text('Assinatura do responsável'), findsOneWidget);
      expect(find.text('Sua assinatura'), findsOneWidget);
      expect(find.text('Recusar contrato'), findsOneWidget);
      expect(
        find.widgetWithText(VanepPrimaryButton, 'Atualizar status'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'signing unavailable: maintenance copy, no banner, no personal data, no refuse',
    (tester) async {
      await pumpBlocked(
        tester,
        blockedContract(signatureStatus: SignatureStatus.notSent),
        signingPhase: ContractSigningPhase.signingUnavailable,
      );

      expect(find.text('Assinatura indisponível no momento'), findsOneWidget);
      expect(
        find.text(
          'Estamos passando por uma manutenção temporária. Tente novamente em '
          'breve.',
        ),
        findsOneWidget,
      );
      expect(find.byType(VanepNoticeBanner), findsNothing);
      expect(find.text('Ver dados pessoais'), findsNothing);
      expect(find.text('Recusar contrato'), findsNothing);
      expect(find.text('Ver contrato'), findsOneWidget);
      expect(find.byType(VanepTimeline), findsOneWidget);

      await tester.tap(find.byTooltip('Atualizar'));
      verify(detail.refresh).called(1);
    },
  );

  testWidgets(
    'while refreshing: shows loading on Atualizar status and disables AppBar refresh',
    (tester) async {
      await pumpBlocked(
        tester,
        blockedContract(signatureStatus: SignatureStatus.notSent),
        signingPhase: ContractSigningPhase.signingUnavailable,
        isRefreshing: true,
      );

      final primary = tester.widget<VanepPrimaryButton>(
        find.byType(VanepPrimaryButton),
      );
      expect(primary.isLoading, isTrue);

      final appBarRefresh = tester.widget<IconButton>(
        find.ancestor(
          of: find.byIcon(Icons.refresh),
          matching: find.byType(IconButton),
        ),
      );
      expect(appBarRefresh.onPressed, isNull);

      await tester.tap(find.byTooltip('Atualizar'));
      verifyNever(detail.refresh);
    },
  );

  testWidgets('document failed: semantics read state to screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpBlocked(
      tester,
      blockedContract(
        signatureStatus: SignatureStatus.notSent,
        document: const TestContractDocumentInfo.failed(),
      ),
    );

    expect(find.text('Não foi possível gerar o contrato'), findsOneWidget);
    expect(find.text('A equipe Vanep já está resolvendo'), findsOneWidget);
    expect(find.text('Recusar contrato'), findsNothing);
    expect(find.text('Ver dados pessoais'), findsNothing);

    final accepted = tester.getSemantics(find.text('Aceite da proposta')).label;
    final prepare = tester
        .getSemantics(find.text('Preparação do contrato'))
        .label;
    final sign = tester.getSemantics(find.text('Assinatura do contrato')).label;
    expect(accepted, contains('Concluído\nAceite da proposta'));
    expect(prepare, contains('Não concluído\nPreparação do contrato'));
    expect(sign, contains('Próxima etapa\nAssinatura do contrato'));
    semantics.dispose();
  });

  testWidgets('your email invalid: current step reads Etapa atual semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpBlocked(
      tester,
      blockedContract(
        sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
      ),
    );

    final step = tester
        .getSemantics(find.text('Atualizar e-mail em Dados pessoais'))
        .label;
    expect(step, contains('Etapa atual\nAtualizar e-mail em Dados pessoais'));
    semantics.dispose();
  });

  testWidgets(
    'ContractReadOnlyPage hides status/amendment note, opens clauses/PDF and omits empty menu',
    (tester) async {
      tester.view.physicalSize = const Size(430, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      whenListen(
        detail,
        const Stream<ContractDetailState>.empty(),
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: blockedContract(),
          summary: TestContractSummary(),
        ),
      );
      await tester.pumpWidget(
        localizedHarness(
          BlocProvider<ContractDetailCubit>.value(
            value: detail,
            child: ContractReadOnlyPage(
              viewer: ContractViewer.client,
              onOpenClauses: (_) => calls.add('clauses'),
              onOpenPdf: (_, signedVersion) =>
                  calls.add('pdf ${signedVersion ?? 'original'}'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Resumo do contrato'), findsOneWidget);
      expect(find.text('Cláusulas em destaque'), findsOneWidget);
      expect(find.text('Contrato em PDF'), findsOneWidget);
      expect(find.text('Revisar e assinar'), findsNothing);
      expect(
        find.text(
          'Alterações de escola, endereço ou dias exigem aditivo aceito pelas '
          'duas partes.',
        ),
        findsNothing,
      );

      await tester.tap(find.text('Cláusulas em destaque'));
      await tester.tap(find.text('Contrato em PDF'));
      expect(calls, ['clauses', 'pdf original']);

      final emptyDetail = MockContractDetailCubit();
      whenListen(
        emptyDetail,
        const Stream<ContractDetailState>.empty(),
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: blockedContract(document: null),
        ),
      );
      await tester.pumpWidget(
        localizedHarness(
          BlocProvider<ContractDetailCubit>.value(
            value: emptyDetail,
            child: ContractReadOnlyPage(
              viewer: ContractViewer.client,
              onOpenClauses: (_) => calls.add('clauses'),
              onOpenPdf: (_, _) => calls.add('pdf'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Cláusulas em destaque'), findsNothing);
      expect(find.text('Contrato em PDF'), findsNothing);
    },
  );
}
