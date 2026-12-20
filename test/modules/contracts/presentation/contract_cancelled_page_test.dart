import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_outcome_header.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_cancelled_widgets.dart';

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

  final clientSignedAt = DateTime(2026, 12, 3, 15, 10);
  final driverSignedAt = DateTime(2026, 12, 4, 8, 42);

  setUp(() {
    detail = MockContractDetailCubit();
    signing = MockContractSigningCubit();
    calls = [];
    when(detail.load).thenAnswer((_) async {});
    when(detail.refresh).thenAnswer((_) async {});
    when(() => signing.isClosed).thenReturn(false);
  });

  Contract cancelled(
    ContractCancelReason? reason, {
    ContractRefusalReason? refusal,
    DateTime? clientAt,
    DateTime? driverAt,
    String? signedPdf,
  }) {
    return TestContract(
      token: 'c1',
      status: ContractStatus.cancelled,
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      driverToken: 'driver-1',
      items: const [pedro],
      createdAt: DateTime(2026, 12, 1, 10, 12),
      signature: TestContractSignature(
        status: SignatureStatus.cancelled,
        clientSignedAt: clientAt,
        driverSignedAt: driverAt,
        signedPdfSha256: signedPdf,
        cancelReason: reason,
        refusalReason: refusal,
      ),
    );
  }

  Future<void> pumpCancelled(
    WidgetTester tester,
    Contract contract, {
    ContractViewer viewer = ContractViewer.client,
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
              onRefuse: (_) async => null,
              onTalkToDriver: (_) => calls.add('chat'),
              onSeeVanStudents: (_) => calls.add('van'),
              onCancelledAction: (contract, action) =>
                  calls.add('${action.name} ${contract.driverToken}'),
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

  List<String> timelineLabels(WidgetTester tester) => [
    for (final entry
        in tester.widget<VanepTimeline>(find.byType(VanepTimeline)).entries)
      entry.label,
  ];

  testWidgets('the parts, in order, for a driver who refused', (tester) async {
    await pumpCancelled(
      tester,
      cancelled(
        ContractCancelReason.driverRefused,
        refusal: ContractRefusalReason.noSeats,
        clientAt: clientSignedAt,
      ),
    );

    expect(find.byType(CloseButton), findsOneWidget);
    expect(find.text('Contrato'), findsNothing);
    final header = tester.widget<VanepOutcomeHeader>(
      find.byType(VanepOutcomeHeader),
    );
    expect(header.icon, Icons.block);
    expect(header.tone, VanepOutcomeTone.danger);
    expect(header.title, 'Contrato cancelado');
    expect(header.subtitle, isNull);
    final card = find.byType(ContractCancelledReasonCard);
    expect(
      find.descendant(of: card, matching: find.byType(VanepInitialAvatar)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('João recusou o contrato')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Seu motorista')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Não tenho mais vaga')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text('Este contrato não vale para nenhuma das partes.'),
      ),
      findsOneWidget,
    );
    final timeline = tester.widget<VanepTimeline>(find.byType(VanepTimeline));
    expect(timeline.marker, VanepTimelineMarker.icon);
    expect(timelineLabels(tester), [
      'Aceite da proposta',
      'Sua assinatura',
      'João recusou',
    ]);
    expect(find.text('01/12 às 10:12'), findsOneWidget);
    expect(find.text('03/12 às 15:10'), findsOneWidget);
    expect(find.text('Resumo do contrato'), findsOneWidget);
    expect(find.text('João Pedro Lima'), findsOneWidget);
    expect(find.text('Master · QJK2D87'), findsOneWidget);
    expect(find.text('Cancelado'), findsNothing);
    expect(find.text('Valor'), findsOneWidget);
    expect(find.text('Aluno'), findsOneWidget);
    expect(find.text('Pedro Oliveira · Colégio Delta'), findsOneWidget);
    expect(find.text('Período'), findsOneWidget);
    expect(find.text('Contrato assinado (PDF)'), findsNothing);
    expect(
      find.text(
        'Pedro está livre para outro motorista. Busque de novo e peça um '
        'orçamento.',
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.search), findsNWidgets(2));
    expect(
      find.widgetWithText(VanepPrimaryButton, 'Buscar outro motorista'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(VanepSecondaryButton, 'Falar com a equipe Vanep'),
      findsOneWidget,
    );
    final top = tester.getTopLeft(find.byType(VanepOutcomeHeader)).dy;
    final red = tester.getTopLeft(card);
    final signatures = tester.getTopLeft(find.text('Assinaturas'));
    final summary = tester.getTopLeft(find.text('Resumo do contrato'));
    final next = tester.getTopLeft(find.byType(VanepNoticeBanner).last);
    expect(top, lessThan(red.dy));
    expect(red.dy, lessThan(signatures.dy));
    expect(signatures.dy, lessThan(summary.dy));
    expect(summary.dy, lessThan(next.dy));
  });

  testWidgets('the lines read their state to screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCancelled(
      tester,
      cancelled(ContractCancelReason.adminCancelled, clientAt: clientSignedAt),
    );

    final label = tester.getSemantics(find.text('Sua assinatura')).label;
    expect(label, contains('Concluído, Sua assinatura'));
    expect(label, contains('Não chegou a vez, Assinatura do motorista'));
    expect(label, contains('Encerrado, Cancelado pela equipe Vanep'));
    semantics.dispose();
  });

  testWidgets('the driver sees the client and their own actions', (
    tester,
  ) async {
    await pumpCancelled(
      tester,
      cancelled(
        ContractCancelReason.clientRefused,
        refusal: ContractRefusalReason.foundAnotherTransport,
      ),
      viewer: ContractViewer.driver,
    );

    expect(find.text('Maria Oliveira'), findsOneWidget);
    expect(find.text('Responsável'), findsOneWidget);
    expect(find.text('Maria recusou o contrato'), findsOneWidget);
    expect(find.text('Seu motorista'), findsNothing);
    expect(find.text('Encontrei outro transporte'), findsOneWidget);
    expect(
      find.text('A vaga de Pedro na sua van continua livre.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.event_seat_outlined), findsOneWidget);
    expect(
      find.widgetWithText(VanepPrimaryButton, 'Ver negociações'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(VanepSecondaryButton, 'Falar com a equipe Vanep'),
      findsOneWidget,
    );
  });

  testWidgets('cancelled after signing: no longer valid, no signed PDF', (
    tester,
  ) async {
    await pumpCancelled(
      tester,
      cancelled(
        ContractCancelReason.adminCancelled,
        clientAt: clientSignedAt,
        driverAt: driverSignedAt,
      ),
    );

    expect(find.text('A equipe Vanep cancelou o contrato'), findsOneWidget);
    expect(find.text('V'), findsOneWidget);
    expect(
      find.text('Este contrato não vale mais para nenhuma das partes.'),
      findsOneWidget,
    );
    expect(timelineLabels(tester).last, 'Cancelado pela equipe Vanep');
    expect(find.text('Contrato assinado (PDF)'), findsNothing);
  });

  testWidgets('your own refusal shows your avatar, and "Outro" no reason box', (
    tester,
  ) async {
    await pumpCancelled(
      tester,
      cancelled(
        ContractCancelReason.clientRefused,
        refusal: ContractRefusalReason.other,
      ),
    );

    final card = find.byType(ContractCancelledReasonCard);
    expect(
      find.descendant(of: card, matching: find.byType(Text)),
      findsNWidgets(3),
    );
    expect(find.text('Você recusou o contrato'), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.byType(VanepInitialAvatar)),
      findsOneWidget,
    );
    expect(find.descendant(of: card, matching: find.text('M')), findsOneWidget);
  });

  testWidgets('a deadline shows its icon, with no reason box', (tester) async {
    await pumpCancelled(
      tester,
      cancelled(ContractCancelReason.signatureExpired),
    );

    expect(find.text('Você não assinou no prazo'), findsNWidgets(2));
    expect(find.byIcon(Icons.timer_off_outlined), findsOneWidget);
  });

  testWidgets('each button hands its action to the app', (tester) async {
    await pumpCancelled(
      tester,
      cancelled(ContractCancelReason.signatureExpired),
    );

    await tester.tap(find.text('Pedir novo orçamento'));
    await tester.tap(find.text('Buscar outros motoristas'));
    await tester.pump();

    expect(calls, ['requestQuote driver-1', 'searchDrivers driver-1']);
  });

  testWidgets('a cancelled contract without a signature keeps VAN-31', (
    tester,
  ) async {
    await pumpCancelled(tester, TestContract(status: ContractStatus.cancelled));

    expect(find.byType(VanepOutcomeHeader), findsNothing);
    expect(find.text('Contrato'), findsOneWidget);
    expect(find.text('Cancelado'), findsOneWidget);
  });

  testWidgets('competing contract cancelled for client (R8)', (tester) async {
    await pumpCancelled(
      tester,
      cancelled(ContractCancelReason.contractedElsewhere),
    );

    expect(find.text('Contrato cancelado'), findsOneWidget);
    expect(find.text('Contrato firmado com outro motorista'), findsOneWidget);
    expect(
      find.text(
        'Pedro já tem contrato assinado para os mesmos dias e trechos.',
      ),
      findsOneWidget,
    );
    expect(
      timelineLabels(tester).last,
      'Cancelado: contrato firmado com outro motorista',
    );
    expect(
      find.widgetWithText(VanepPrimaryButton, 'Ver contratos'),
      findsOneWidget,
    );

    await tester.tap(find.text('Ver contratos'));
    await tester.pump();
    expect(calls, ['seeContracts driver-1']);
  });

  testWidgets('competing contract cancelled for driver (M4)', (tester) async {
    await pumpCancelled(
      tester,
      cancelled(ContractCancelReason.contractedElsewhere),
      viewer: ContractViewer.driver,
    );

    expect(find.text('Contrato cancelado'), findsOneWidget);
    expect(find.text('A família contratou outro motorista'), findsOneWidget);
    expect(
      find.text('Maria Oliveira assinou com outro motorista.'),
      findsOneWidget,
    );
    expect(
      find.text('Este contrato não vale para nenhuma das partes.'),
      findsOneWidget,
    );
    expect(
      timelineLabels(tester).last,
      'Cancelado: a família contratou outro motorista',
    );
    expect(find.text('A vaga na van continua livre.'), findsOneWidget);
    expect(
      find.widgetWithText(VanepPrimaryButton, 'Ver negociações'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(VanepSecondaryButton, 'Falar com a equipe Vanep'),
      findsOneWidget,
    );
  });
}
