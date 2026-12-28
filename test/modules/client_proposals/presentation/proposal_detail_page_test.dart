import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_comparison_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_detail_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

import '../../../core/domain/postal_address_fixture.dart';
import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../../negotiations/negotiations_mocks.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

const nbsp = ' ';

void main() {
  late MockProposalDetailCubit cubit;
  late List<String> calls;
  late ProposalDeclineOutcome? declineOutcome;

  setUpAll(registerNegotiationFallbackValues);

  setUp(() {
    cubit = MockProposalDetailCubit();
    calls = [];
    declineOutcome = null;
    when(cubit.load).thenAnswer((_) async {});
    when(cubit.requestAccept).thenAnswer((_) async {});
    when(() => cubit.accept(any())).thenAnswer((_) async {});
    when(cubit.cancelRequest).thenAnswer((_) async {});
    when(() => cubit.showVersion(any())).thenAnswer((_) async {});
  });

  ProposalDetailState proposalState(
    Proposal proposal, {
    List<Proposal>? versions,
  }) {
    return ProposalDetailState(
      status: ProposalDetailStatus.ready,
      proposalToken: proposal.token,
      request: testProposalForSiblings,
      proposal: proposal,
      versions: versions ?? [testVersion1, testVersion2],
    );
  }

  Future<void> pumpDetail(
    WidgetTester tester,
    ProposalDetailState state, {
    Stream<ProposalDetailState> changes = const Stream.empty(),
  }) async {
    tester.view.physicalSize = const Size(430, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(cubit, changes, initialState: state);
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<ProposalDetailCubit>.value(
          value: cubit,
          child: ProposalDetailPage(
            clock: () => testProposalsNow,
            actions: ProposalDetailActions(
              onChat: (request) => calls.add('chat'),
              onAskAdjustment: (request, proposal) async {
                calls.add('adjust ${proposal.version}');
                return true;
              },
              onDecline: (request, proposal) async {
                calls.add('decline ${proposal.version}');
                return declineOutcome;
              },
              onAccepted: (request, proposal) => calls.add('accepted'),
              onOpenPersonalAddress: () async => calls.add('address'),
              onOpenContract: (token) => calls.add('contract $token'),
            ),
          ),
        ),
      ),
    );
  }

  group('an open proposal', () {
    testWidgets('shows the header, the driver without the van and the price', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('Proposta'), findsOneWidget);
      expect(find.text('Para Ana e Pedro'), findsOneWidget);
      expect(find.text('Carlos Souza'), findsOneWidget);
      expect(find.text('4,8'), findsOneWidget);
      expect(find.text('VERSÃO 2'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VanepChip),
          matching: find.text('Expira em 31/10'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('R\$${nbsp}300/mês · 12x', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('R\$${nbsp}3.600 no total'), findsOneWidget);
      expect(find.byIcon(Icons.verified), findsOneWidget);
    });

    testWidgets('shows each student by the full name only', (tester) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('Alunos'), findsOneWidget);
      expect(find.text('Ana Souza'), findsOneWidget);
      expect(find.text('Pedro Souza'), findsOneWidget);
      expect(find.textContaining('anos'), findsNothing);
      expect(find.text('Dias e trechos'), findsNothing);
    });

    testWidgets('shows the terms and the message', (tester) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('15 fev a 17 dez 2027'), findsOneWidget);
      expect(find.text('Dia 10'), findsOneWidget);
      expect(find.text('IPCA na renovação'), findsOneWidget);
      expect(find.text('Aviso de 30 dias + 10%'), findsOneWidget);
      expect(find.text('Taxa de reserva'), findsNothing);
      expect(find.text('Consigo buscar 10 minutos antes.'), findsOneWidget);
      expect(
        find.text(
          'Em caso de aceite, o contrato é gerado para revisão e assinatura.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a student opens the detail with the school, days and times', (
      tester,
    ) async {
      final proposal = TestProposal(
        token: testVersion2.token,
        version: 2,
        driverWaitToleranceMinutes: 5,
        items: [
          TestProposalItem(
            dependentToken: testAna.token,
            dependentName: testAna.name,
            dependentFirstName: 'Ana',
            schoolName: 'Colégio Delta',
            pickupAddress: const TestPostalAddress(),
            slots: roundTripSlotsOn([Weekday.monday, Weekday.tuesday]),
          ),
        ],
      );

      await pumpDetail(tester, proposalState(proposal, versions: [proposal]));
      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Proposta de Carlos Souza'), findsOneWidget);
      expect(find.text('Colégio Delta'), findsOneWidget);
      expect(find.text('QNL 22'), findsOneWidget);
      expect(
        find.text('O motorista vê apenas o bairro até o aceite.'),
        findsOneWidget,
      );
      expect(find.text('Dias e trechos'), findsOneWidget);
      expect(find.text('Horários'), findsNothing);
      expect(find.text('12:05'), findsWidgets);
      expect(find.text('18:00'), findsWidgets);
      expect(find.text('Espera no ponto'), findsOneWidget);
      expect(find.text('até 5 min'), findsOneWidget);
    });

    testWidgets('a reservation fee shows only its amount', (tester) async {
      final proposal = TestProposal(
        token: testVersion2.token,
        version: 2,
        enrollmentFeeCents: 15000,
      );

      await pumpDetail(tester, proposalState(proposal, versions: [proposal]));

      expect(find.text('Taxa de reserva'), findsOneWidget);
      expect(find.text('R\$${nbsp}150'), findsOneWidget);
    });

    testWidgets('a second version shows the difference and the comparison', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      final value = find.byType(ProposalValueCard);
      expect(
        find.descendant(of: value, matching: find.text('R\$${nbsp}480')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: value, matching: find.byIcon(Icons.arrow_downward)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('R\\\$${nbsp}480 a menos no total')),
        findsOneWidget,
      );
      expect(find.textContaining('versão 1'), findsNothing);
      final compare = find.widgetWithText(ProposalLinkButton, 'Comparar');
      expect(
        find.descendant(
          of: compare,
          matching: find.byIcon(Icons.compare_arrows),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: compare,
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );

      await tester.tap(find.text('Comparar'));
      await tester.pumpAndSettle();

      expect(find.byType(ProposalComparisonPage), findsOneWidget);
      expect(find.text('R\$${nbsp}340/mês · 12x'), findsOneWidget);
    });

    testWidgets('the value card has the same space above and below', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      final card = tester.getRect(find.byType(ProposalValueCard));
      final chip = tester.getRect(find.byType(VanepChip));
      final compare = tester.getRect(find.text('Comparar'));
      final total = tester.getRect(find.text('R\$${nbsp}3.600 no total'));
      final divider = tester.getRect(
        find.descendant(
          of: find.byType(ProposalValueCard),
          matching: find.byType(Divider),
        ),
      );

      final topGap = chip.top - card.top;
      final bottomGap = card.bottom - compare.bottom;
      expect((bottomGap - topGap).abs(), lessThanOrEqualTo(1));
      final aboveDivider = divider.top - total.bottom;
      final belowDivider = compare.top - divider.bottom;
      expect((aboveDivider - belowDivider).abs(), lessThanOrEqualTo(2));
    });

    testWidgets('a higher total shows the increase without green', (
      tester,
    ) async {
      final pricier = TestProposal(
        token: 'proposal-carlos-v2-pricier',
        serviceRequestToken: testProposalForSiblings.token,
        version: 2,
        installmentAmountCents: 36000,
        totalAmountCents: 432000,
      );
      await pumpDetail(
        tester,
        proposalState(pricier, versions: [testVersion1, pricier]),
      );

      expect(
        find.bySemanticsLabel(RegExp('R\\\$${nbsp}240 a mais no total')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    });

    testWidgets('more installments with the same total is not a discount', (
      tester,
    ) async {
      final previous = TestProposal(
        token: testVersion1.token,
        serviceRequestToken: testProposalForSiblings.token,
        installments: 10,
        installmentAmountCents: 40800,
        totalAmountCents: 408000,
      );
      final current = TestProposal(
        token: 'proposal-carlos-v2-installments',
        serviceRequestToken: testProposalForSiblings.token,
        version: 2,
        installments: 12,
        installmentAmountCents: 34000,
        totalAmountCents: 408000,
      );
      await pumpDetail(
        tester,
        proposalState(current, versions: [previous, current]),
      );

      final summary = find.byType(PriceChangeSummary);
      expect(find.byIcon(Icons.arrow_downward), findsNothing);
      expect(find.byIcon(Icons.arrow_upward), findsNothing);
      expect(
        find.descendant(of: summary, matching: find.text('10x')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('12x')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byIcon(Icons.arrow_forward),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('De 10 para 12 parcelas')),
        findsOneWidget,
      );
    });

    testWidgets('a new total and new installments show both', (tester) async {
      final previous = TestProposal(
        token: testVersion1.token,
        serviceRequestToken: testProposalForSiblings.token,
        installments: 10,
        installmentAmountCents: 40800,
        totalAmountCents: 408000,
      );
      final current = TestProposal(
        token: 'proposal-carlos-v2-both',
        serviceRequestToken: testProposalForSiblings.token,
        version: 2,
        installments: 12,
        installmentAmountCents: 29000,
        totalAmountCents: 348000,
      );
      await pumpDetail(
        tester,
        proposalState(current, versions: [previous, current]),
      );

      final summary = find.byType(PriceChangeSummary);
      expect(
        find.descendant(of: summary, matching: find.text('R\$${nbsp}600')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: summary,
          matching: find.byIcon(Icons.arrow_downward),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('10x')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: summary, matching: find.text('12x')),
        findsOneWidget,
      );
    });

    testWidgets('a proposal that expires within two days shows it in amber', (
      tester,
    ) async {
      final expiring = TestProposal(
        token: 'proposal-expiring',
        serviceRequestToken: testProposalForSiblings.token,
        version: 2,
        installmentAmountCents: 30000,
        validUntil: testProposalsNow.add(const Duration(days: 1)),
      );
      await pumpDetail(
        tester,
        proposalState(expiring, versions: [testVersion1, expiring]),
      );

      expect(
        tester.widget<VanepExpiryChip>(find.byType(VanepExpiryChip)).isUrgent,
        isTrue,
      );
    });

    testWidgets('a proposal with days left keeps the expiry gray', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(
        tester.widget<VanepExpiryChip>(find.byType(VanepExpiryChip)).isUrgent,
        isFalse,
      );
    });

    testWidgets('a first version has no comparison', (tester) async {
      await pumpDetail(
        tester,
        proposalState(testVersion2, versions: [testVersion2]),
      );

      expect(find.text('Comparar'), findsNothing);
      expect(find.byIcon(Icons.arrow_downward), findsNothing);
    });

    testWidgets('the history lists the events with the open version', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('Histórico'), findsOneWidget);
      expect(find.text('Pedido de orçamento'), findsOneWidget);
      expect(find.text('Versão 1'), findsOneWidget);
      expect(find.text('Ajuste pedido · R\$\u00a0290'), findsOneWidget);
      expect(find.text('Versão 2'), findsOneWidget);
      expect(find.text('Atual'), findsNothing);
      final dots = tester.widgetList<VanepCurrentDot>(
        find.byType(VanepCurrentDot),
      );
      expect(
        [for (final dot in dots) dot.isCurrent],
        [false, false, false, true],
      );
      final entries = tester.widgetList<NegotiationHistoryEntry>(
        find.byType(NegotiationHistoryEntry),
      );
      expect(
        [for (final entry in entries) entry.showsConnector],
        [true, true, true, false],
      );
    });

    testWidgets('the footer asks for a change and starts the accept', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      final footer = find.byType(DetailFooter);
      Finder inFooter(String text) =>
          find.descendant(of: footer, matching: find.text(text));
      expect(inFooter('Pedir ajuste'), findsOneWidget);
      expect(inFooter('Aceitar'), findsOneWidget);
      expect(inFooter('Recusar proposta'), findsNothing);

      await tester.tap(find.text('Recusar proposta'));
      await tester.pump();
      await tester.tap(find.text('Pedir ajuste'));
      await tester.pump();
      await tester.tap(find.text('Aceitar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Conversar'));

      expect(calls, ['decline 2', 'adjust 2', 'chat']);
      verify(cubit.requestAccept).called(1);
      verify(cubit.load).called(1);
      verifyNever(() => cubit.accept(any()));
    });

    Future<StreamController<ProposalDetailState>> pumpWithChanges(
      WidgetTester tester,
    ) async {
      final changes = StreamController<ProposalDetailState>();
      addTearDown(changes.close);
      await pumpDetail(
        tester,
        proposalState(testVersion2),
        changes: changes.stream,
      );
      return changes;
    }

    Future<void> prompt(
      WidgetTester tester,
      StreamController<ProposalDetailState> changes,
      AcceptPrompt acceptPrompt,
    ) async {
      changes.add(
        proposalState(testVersion2).copyWith(acceptPrompt: acceptPrompt),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the consent prompt accepts only after the box is checked', (
      tester,
    ) async {
      final changes = await pumpWithChanges(tester);
      await prompt(tester, changes, const AcceptConsentPrompt());

      expect(find.text('Aceitar proposta'), findsOneWidget);
      expect(find.text('Carlos Souza'), findsWidgets);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Aceitar').last);
      await tester.pumpAndSettle();

      verify(() => cubit.accept(const ChildDataConsent.granted())).called(1);
    });

    testWidgets('going back from the consent does not accept', (tester) async {
      final changes = await pumpWithChanges(tester);
      await prompt(tester, changes, const AcceptConsentPrompt());

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('Aceitar proposta'), findsNothing);
      verifyNever(() => cubit.accept(any()));
    });

    for (final (rejection, actionLabel, call) in [
      (AcceptRejection.slotTaken, 'Pedir ajuste', 'adjust 2'),
      (AcceptRejection.stale, 'Pedir ajuste', 'adjust 2'),
      (AcceptRejection.expired, 'Abrir conversa', 'chat'),
      (AcceptRejection.clientAddressRequired, 'Cadastrar', 'address'),
      (AcceptRejection.driverPending, 'Abrir conversa', 'chat'),
    ]) {
      testWidgets('the ${rejection.name} sheet runs its action and reloads', (
        tester,
      ) async {
        final changes = await pumpWithChanges(tester);
        await prompt(tester, changes, AcceptRejectionPrompt(rejection));

        await tester.tap(find.text(actionLabel).last);
        await tester.pumpAndSettle();

        expect(calls, [call]);
        verify(cubit.load).called(1);
      });
    }

    testWidgets('closing a rejection sheet reloads the proposal', (
      tester,
    ) async {
      final changes = await pumpWithChanges(tester);
      await prompt(
        tester,
        changes,
        const AcceptRejectionPrompt(AcceptRejection.expired),
      );

      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      expect(calls, isEmpty);
      verify(cubit.load).called(1);
    });

    testWidgets('a proposal held by the driver documents says so', (
      tester,
    ) async {
      final held = TestProposal(
        token: testVersion2.token,
        version: 2,
        items: testVersion2.items,
        validUntil: testVersion2.validUntil,
        awaitingCredentials: true,
      );
      await pumpDetail(tester, proposalState(held));

      expect(find.text('Aguardando liberação'), findsOneWidget);
      expect(
        find.text('O motorista está regularizando documentos.'),
        findsOneWidget,
      );
      final accept = tester.widget<VanepPrimaryButton>(
        find.descendant(
          of: find.byType(DetailFooter),
          matching: find.byType(VanepPrimaryButton),
        ),
      );
      expect(accept.onPressed, isNull);
      await tester.tap(find.text('Pedir ajuste'));
      await tester.pump();

      expect(calls, ['adjust 2']);
    });

    testWidgets('an open proposal not held has no release banner', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('Aguardando liberação'), findsNothing);
    });

    testWidgets('a decline that finds the negotiation changed reloads it', (
      tester,
    ) async {
      declineOutcome = ProposalDeclineOutcome.outdated;
      await pumpDetail(tester, proposalState(testVersion2));

      await tester.tap(find.text('Recusar proposta'));
      await tester.pumpAndSettle();

      verify(cubit.load).called(1);
      expect(find.byType(ProposalDetailPage), findsOneWidget);
    });

    testWidgets('an accepted proposal opens the accepted screen', (
      tester,
    ) async {
      final changes = StreamController<ProposalDetailState>();
      addTearDown(changes.close);
      await pumpDetail(
        tester,
        proposalState(testVersion2),
        changes: changes.stream,
      );

      final accepted = TestProposal(
        token: testVersion2.token,
        version: 2,
        status: ProposalStatus.accepted,
      );
      changes.add(
        proposalState(testVersion2)
            .copyWith(proposal: accepted, acceptedProposal: accepted),
      );
      await tester.pump();

      expect(calls, ['accepted']);
    });
  });

  testWidgets('a replaced version is read-only with a link to the current', (
    tester,
  ) async {
    await pumpDetail(tester, proposalState(testVersion1));

    expect(find.text('Aceitar'), findsNothing);
    expect(find.text('Recusar proposta'), findsNothing);
    expect(
      find.text('Esta versão foi substituída por uma mais nova.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Ver a versão atual'));

    verify(() => cubit.showVersion(testVersion2.token)).called(1);
  });

  testWidgets('a closed proposal is read-only with the outcome', (
    tester,
  ) async {
    final declined = TestProposal(
      token: testVersion2.token,
      version: 2,
      status: ProposalStatus.declined,
    );

    await pumpDetail(tester, proposalState(declined, versions: [declined]));

    expect(find.text('Aceitar'), findsNothing);
    expect(find.text('Situação: Recusada'), findsOneWidget);
  });

  testWidgets('an accepted proposal with its contract offers to see it', (
    tester,
  ) async {
    final accepted = TestProposal(
      token: testVersion2.token,
      version: 2,
      status: ProposalStatus.accepted,
      contractToken: 'contract-1',
    );

    await pumpDetail(tester, proposalState(accepted, versions: [accepted]));
    await tester.tap(find.text('Ver contrato'));

    expect(calls, ['contract contract-1']);
  });

  testWidgets('an accepted proposal without a contract has no link', (
    tester,
  ) async {
    final accepted = TestProposal(
      token: testVersion2.token,
      version: 2,
      status: ProposalStatus.accepted,
    );

    await pumpDetail(tester, proposalState(accepted, versions: [accepted]));

    expect(find.text('Ver contrato'), findsNothing);
  });

  group('a request without a proposal', () {
    final requestState = ProposalDetailState(
      status: ProposalDetailStatus.ready,
      request: TestClientServiceRequest(
        token: testRequestForLucas.token,
        driverName: 'João Lima',
        notes: 'Lucas sai às 11h30.',
        items: testRequestForLucas.items,
        expiresAt: DateTime(2026, 10, 27, 14),
      ),
    );

    testWidgets('shows what was asked and offers to cancel it', (tester) async {
      await pumpDetail(tester, requestState);

      expect(find.text('Pedido'), findsOneWidget);
      expect(find.text('João Lima'), findsOneWidget);
      expect(find.text('Lucas Souza'), findsOneWidget);
      expect(find.textContaining('anos'), findsNothing);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(find.text('Dias e trechos'), findsNothing);
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('1º fev 2027'), findsOneWidget);
      expect(find.text('Lucas sai às 11h30.'), findsOneWidget);
      expect(find.text('Prazo de resposta'), findsOneWidget);
      expect(find.text('27/10 14:00'), findsOneWidget);
      expect(find.text('Pedido de orçamento'), findsOneWidget);
      expect(find.text('Aceitar'), findsNothing);

      await tester.tap(find.text('Cancelar pedido'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar pedido').last);
      await tester.pumpAndSettle();

      verify(cubit.cancelRequest).called(1);
    });
  });

  testWidgets('a negotiation that no longer exists says so and leaves', (
    tester,
  ) async {
    final changes = StreamController<ProposalDetailState>();
    addTearDown(changes.close);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider<ProposalDetailCubit>.value(
                    value: cubit,
                    child: ProposalDetailPage(
                      actions: ProposalDetailActions(
                        onChat: (_) {},
                        onAskAdjustment: (_, _) async => false,
                        onDecline: (_, _) async => null,
                        onAccepted: (_, _) {},
                        onOpenPersonalAddress: () async {},
                        onOpenContract: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    whenListen(
      cubit,
      changes.stream,
      initialState: proposalState(testVersion2),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    changes.add(
      const ProposalDetailState(status: ProposalDetailStatus.notFound),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProposalDetailPage), findsNothing);
    expect(
      find.text('Esta negociação não está mais disponível.'),
      findsOneWidget,
    );
  });

  testWidgets('a declined proposal leaves the detail', (tester) async {
    tester.view.physicalSize = const Size(430, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      const Stream<ProposalDetailState>.empty(),
      initialState: proposalState(testVersion2),
    );
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider<ProposalDetailCubit>.value(
                    value: cubit,
                    child: ProposalDetailPage(
                      actions: ProposalDetailActions(
                        onChat: (_) {},
                        onAskAdjustment: (_, _) async => false,
                        onDecline: (_, _) async =>
                            ProposalDeclineOutcome.declined,
                        onAccepted: (_, _) {},
                        onOpenPersonalAddress: () async {},
                        onOpenContract: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recusar proposta'));
    await tester.pumpAndSettle();

    expect(find.byType(ProposalDetailPage), findsNothing);
    verifyNever(cubit.load);
  });

  testWidgets(
    'a request withdrawn for another contract shows closure header and chat',
    (tester) async {
      final closedProposal = TestProposal(
        token: 'proposal-closed',
        serviceRequestToken: 'request-elsewhere',
        status: ProposalStatus.withdrawn,
      );
      await pumpDetail(
        tester,
        ProposalDetailState(
          status: ProposalDetailStatus.ready,
          proposalToken: closedProposal.token,
          request: TestClientServiceRequest(
            token: 'request-elsewhere',
            status: ServiceRequestStatus.withdrawn,
            withdrawalReason:
                ServiceRequestWithdrawalReason.contractedElsewhere,
            items: [testItemFor(testPedro)],
          ),
          proposal: closedProposal,
          versions: [closedProposal],
        ),
      );

      expect(find.text('PEDIDO ENCERRADO'), findsOneWidget);
      expect(find.text('Contrato firmado com outro motorista'), findsOneWidget);
      expect(find.text('Encerrada'), findsOneWidget);

      await tester.tap(find.text('Abrir conversa'));
      expect(calls, ['chat']);
    },
  );

  testWidgets(
    'a request cancelled by the family shows cancellation header and chat',
    (tester) async {
      final closedProposal = TestProposal(
        token: 'proposal-cancelled',
        serviceRequestToken: 'request-cancelled',
        status: ProposalStatus.withdrawn,
      );
      await pumpDetail(
        tester,
        ProposalDetailState(
          status: ProposalDetailStatus.ready,
          proposalToken: closedProposal.token,
          request: TestClientServiceRequest(
            token: 'request-cancelled',
            status: ServiceRequestStatus.withdrawn,
            items: [testItemFor(testPedro)],
          ),
          proposal: closedProposal,
          versions: [closedProposal],
        ),
      );

      expect(find.text('PEDIDO CANCELADO'), findsOneWidget);
      expect(find.text('Pedido cancelado pela família'), findsOneWidget);
      expect(find.text('Encerrada'), findsOneWidget);

      await tester.tap(find.text('Abrir conversa'));
      expect(calls, ['chat']);
    },
  );
}
