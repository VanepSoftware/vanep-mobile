import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_picker_pill.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_segmented_control.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_adjustment_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/adjustment_fields.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/week_schedule_editor.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

const nbsp = '\u00a0';

void main() {
  late MockRequestProposalAdjustment requestAdjustment;

  setUpAll(() => registerFallbackValue(const ProposalAdjustmentDraft()));

  setUp(() {
    requestAdjustment = MockRequestProposalAdjustment();
    when(() => requestAdjustment(any(), any()))
        .thenAnswer((_) async => Ok(testVersion2));
  });

  Future<void> pumpAdjustment(
    WidgetTester tester, {
    Proposal? proposal,
    ClientServiceRequest? request,
  }) async {
    tester.view.physicalSize = const Size(430, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<ProposalAdjustmentCubit>(
          create: (_) => ProposalAdjustmentCubit(
            form: ProposalAdjustmentForm.of(
              proposal ?? testVersion2,
              request ?? testProposalForSiblings,
            ),
            requestAdjustment: requestAdjustment,
            clock: () => testProposalsNow,
          ),
          child: ProposalAdjustmentPage(
            request: request ?? testProposalForSiblings,
          ),
        ),
      ),
    );
  }

  Future<void> choose(WidgetTester tester, String field) async {
    await tester.tap(find.text(field).first);
    await tester.pumpAndSettle();
  }

  bool canSend(WidgetTester tester) =>
      tester
          .widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton))
          .onPressed !=
      null;

  Future<ProposalAdjustmentDraft> sentDraft(WidgetTester tester) async {
    await tester.tap(find.text('Enviar pedido de ajuste'));
    await tester.pump();
    return verify(() => requestAdjustment(testVersion2.token, captureAny()))
            .captured
            .single
        as ProposalAdjustmentDraft;
  }

  testWidgets('shows the driver, the open version and every type', (
    tester,
  ) async {
    await pumpAdjustment(tester);

    expect(find.text('Pedir ajuste'), findsOneWidget);
    expect(find.text('Para Ana e Pedro'), findsOneWidget);
    expect(find.text('Carlos Souza'), findsOneWidget);
    expect(find.text('Versão 2 · R\$${nbsp}300/mês · 12x'), findsOneWidget);
    expect(find.text('O que você quer mudar?'), findsOneWidget);
    for (final field in [
      'Valor',
      'Parcelas',
      'Dias e horários',
      'Período do contrato',
      'Outro',
    ]) {
      expect(find.text(field), findsOneWidget);
    }
    expect(find.text('Mensagem'), findsNothing);
    expect(find.text('A versão 2 segue válida até 31/10.'), findsOneWidget);
    expect(canSend(tester), isFalse);
  });

  testWidgets('the page cannot be left while sending', (tester) async {
    final answer = Completer<Result<NegotiationFailure, Proposal>>();
    when(() => requestAdjustment(any(), any()))
        .thenAnswer((_) => answer.future);
    await pumpAdjustment(tester);
    await choose(tester, 'Parcelas');
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();
    await tester.tap(find.text('Enviar pedido de ajuste'));
    await tester.pump();

    final page = tester.element(find.byType(ProposalAdjustmentPage));
    expect(ModalRoute.of(page)!.popDisposition, RoutePopDisposition.doNotPop);
  });

  testWidgets('the price asks for another amount', (tester) async {
    await pumpAdjustment(tester);
    await choose(tester, 'Valor');

    expect(find.text('Hoje R\$${nbsp}300/mês'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '30000');
    await tester.pump();
    expect(canSend(tester), isFalse);
    await tester.enterText(find.byType(TextField).first, '29000');
    await tester.enterText(find.byType(TextField).last, 'Fica melhor assim.');
    await tester.pump();

    expect(
      await sentDraft(tester),
      isA<ProposalAdjustmentDraft>()
          .having(
            (draft) => draft.suggestion,
            'suggestion',
            const PriceSuggestion(installmentAmountCents: 29000),
          )
          .having((draft) => draft.note, 'note', 'Fica melhor assim.'),
    );
  });

  testWidgets('the installments change by one', (tester) async {
    await pumpAdjustment(tester);
    await choose(tester, 'Parcelas');

    expect(find.text('Hoje 12x'), findsOneWidget);
    expect(canSend(tester), isFalse);
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();

    expect(find.text('11x'), findsOneWidget);
    expect(
      (await sentDraft(tester)).suggestion,
      const InstallmentsSuggestion(installments: 11),
    );
  });

  testWidgets('each sibling has a week and only the changed one is sent', (
    tester,
  ) async {
    await pumpAdjustment(tester);
    await choose(tester, 'Dias e horários');

    expect(find.byType(VanepSegmentedControl<int>), findsOneWidget);
    expect(canSend(tester), isFalse);
    await tester.tap(find.text('Pedro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sex').last);
    await tester.pump();

    final suggestion =
        (await sentDraft(tester)).suggestion! as ScheduleSuggestion;
    expect(suggestion.students.single.dependentToken, testPedro.token);
    expect(suggestion.students.single.slots, hasLength(9));
  });

  testWidgets('one student has no selector', (tester) async {
    await pumpAdjustment(
      tester,
      request: TestClientServiceRequest(items: [testItemFor(testPedro)]),
    );
    await choose(tester, 'Dias e horários');

    expect(find.byType(WeekScheduleEditor), findsOneWidget);
    expect(find.byType(VanepSegmentedControl<int>), findsNothing);
  });

  testWidgets('a new end shows the one of today', (tester) async {
    await pumpAdjustment(tester);
    await choose(tester, 'Período do contrato');

    expect(find.byType(AdjustmentDateRow), findsNWidgets(2));
    expect(find.textContaining('Hoje '), findsNothing);
    expect(canSend(tester), isFalse);

    await tester.tap(find.byType(VanepPickerPill).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('10 dez'), findsOneWidget);
    expect(find.text('Hoje 17 dez'), findsOneWidget);
    expect(
      (await sentDraft(tester)).suggestion,
      PeriodSuggestion(
        startsOn: testVersion2.startsOn,
        endsOn: DateTime(2027, 12, 10),
      ),
    );
  });

  testWidgets('"other" takes only a message, counted up to 500', (
    tester,
  ) async {
    await pumpAdjustment(tester);
    await choose(tester, 'Outro');

    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 500);
    expect(find.text('0/500'), findsOneWidget);
    expect(canSend(tester), isFalse);
    await tester.enterText(find.byType(TextField), 'Sem a taxa?');
    await tester.pump();

    expect(find.text('11/500'), findsOneWidget);
    expect((await sentDraft(tester)).suggestion, isNull);
  });

  testWidgets('a failure of the back shows its message', (tester) async {
    when(() => requestAdjustment(any(), any())).thenAnswer(
      (_) async =>
          const Err(NegotiationRejectedFailure(detail: 'Ajuste vazio.')),
    );
    await pumpAdjustment(tester);
    await choose(tester, 'Outro');
    await tester.enterText(find.byType(TextField), 'Sem a taxa?');
    await tester.pump();

    await tester.tap(find.text('Enviar pedido de ajuste'));
    await tester.pump();

    expect(find.text('Ajuste vazio.'), findsOneWidget);
    expect(find.byType(ProposalAdjustmentPage), findsOneWidget);
  });
}
