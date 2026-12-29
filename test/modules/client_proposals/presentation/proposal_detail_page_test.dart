import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_detail_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_skeleton.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_offer_card.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../../core/domain/postal_address_fixture.dart';
import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../../negotiations/negotiations_mocks.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';
import 'proposal_detail_harness.dart';

const nbsp = '\u00a0';

void main() {
  late MockProposalDetailCubit cubit;
  late List<String> calls;

  setUpAll(registerNegotiationFallbackValues);

  setUp(() {
    cubit = buildDetailCubitMock();
    calls = [];
  });

  ProposalDetailState proposalState(
    Proposal proposal, {
    ClientServiceRequest? request,
    List<Proposal>? versions,
    List<ClientServiceRequest> otherProposals = const [],
  }) {
    return ProposalDetailState(
      status: ProposalDetailStatus.ready,
      proposalToken: proposal.token,
      request: request ?? testProposalForSiblings,
      proposal: proposal,
      versions: versions ?? [testVersion1, testVersion2],
      otherProposals: otherProposals,
    );
  }

  Future<void> pumpDetail(
    WidgetTester tester,
    ProposalDetailState state, {
    Stream<ProposalDetailState> changes = const Stream.empty(),
    bool declines = false,
  }) {
    return pumpProposalDetail(
      tester,
      cubit: cubit,
      state: state,
      changes: changes,
      actions: recordedDetailActions(calls, declines: declines),
    );
  }

  group('an open proposal', () {
    testWidgets(
      'shows the driver without the van, the price and the deadline',
      (tester) async {
        await pumpDetail(tester, proposalState(testVersion2));

        expect(find.text('Proposta'), findsOneWidget);
        expect(find.text('Para Ana e Pedro'), findsOneWidget);
        expect(find.text('Carlos Souza'), findsOneWidget);
        expect(find.text('4,8'), findsOneWidget);
        expect(find.byIcon(Icons.verified), findsOneWidget);
        expect(
          find.text('R\$${nbsp}300/mês · 12x', findRichText: true),
          findsOneWidget,
        );
        expect(find.text('Responda até 31/10'), findsOneWidget);
      },
    );

    testWidgets('says how much the month changed and compares the versions', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('40 a menos')), findsOneWidget);

      await tester.tap(find.text('Comparar'));
      await tester.pumpAndSettle();

      expect(find.text('O que mudou'), findsOneWidget);
    });

    testWidgets('a first version has nothing to compare', (tester) async {
      final first = TestProposal(token: 'proposal-first');

      await pumpDetail(tester, proposalState(first, versions: [first]));

      expect(find.text('Comparar'), findsNothing);
      expect(find.byType(MonthlyPriceChange), findsNothing);
    });

    testWidgets('shows each student by the full name only', (tester) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('Ana Souza'), findsOneWidget);
      expect(find.text('Pedro Souza'), findsOneWidget);
      expect(find.textContaining('anos'), findsNothing);
      expect(find.text('Dias e trechos'), findsNothing);
    });

    testWidgets('shows the terms and the message', (tester) async {
      await pumpDetail(tester, proposalState(testVersion2));

      expect(find.text('15 fev a 17 dez'), findsOneWidget);
      expect(find.text('Todo dia 10'), findsOneWidget);
      expect(find.text('IPCA na renovação'), findsOneWidget);
      expect(find.text('Aviso de 30 dias + 10% do saldo'), findsOneWidget);
      expect(find.text('Taxa de reserva'), findsNothing);
      expect(find.text('Recado do motorista'), findsOneWidget);
      expect(find.text('“Consigo buscar 10 minutos antes.”'), findsOneWidget);
      expect(find.text('Histórico'), findsOneWidget);
    });

    testWidgets('a student opens the detail with the school, days and times', (
      tester,
    ) async {
      final proposal = TestProposal(
        token: testVersion2.token,
        version: 2,
        validUntil: testVersion2.validUntil,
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
        validUntil: testVersion2.validUntil,
        enrollmentFeeCents: 15000,
      );

      await pumpDetail(tester, proposalState(proposal, versions: [proposal]));

      expect(find.text('Taxa de reserva'), findsOneWidget);
      expect(find.text('R\$${nbsp}150'), findsOneWidget);
    });

    testWidgets('only a deadline within two days is highlighted', (
      tester,
    ) async {
      bool isUrgent() => tester
          .widget<ProposalAnswerDeadline>(find.byType(ProposalAnswerDeadline))
          .isUrgent;
      await pumpDetail(tester, proposalState(testVersion2));
      expect(isUrgent(), isFalse);

      await tester.pumpWidget(const SizedBox());
      await pumpDetail(
        tester,
        proposalState(
          TestProposal(
            token: 'proposal-expiring',
            version: 2,
            validUntil: testProposalsNow.add(const Duration(days: 1)),
          ),
        ),
      );
      expect(isUrgent(), isTrue);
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

    testWidgets('nothing else is offered while the accept is on its way', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        proposalState(testVersion2).copyWith(isAccepting: true),
      );

      await tester.tap(find.text('Recusar proposta'));
      await tester.pump();
      await tester.tap(find.text('Pedir ajuste'));
      await tester.pump();

      expect(calls, isEmpty);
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

      expect(find.text('Aceitar a proposta?'), findsOneWidget);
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

      expect(find.text('Aceitar a proposta?'), findsNothing);
      verifyNever(() => cubit.accept(any()));
    });

    for (final (rejection, actionLabel, call) in [
      (AcceptRejection.slotTaken, 'Pedir ajuste', 'adjust 2'),
      (AcceptRejection.stale, 'Pedir nova versão', 'adjust 2'),
      (AcceptRejection.expired, 'Buscar outro motorista', 'search'),
      (AcceptRejection.clientAddressRequired, 'Completar endereço', 'address'),
      (AcceptRejection.driverPending, 'Conversar', 'chat'),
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
        const AcceptRejectionPrompt(AcceptRejection.stale),
      );

      await tester.tap(find.text('Agora não'));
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

    testWidgets('a declined proposal is read again on the same page', (
      tester,
    ) async {
      await pumpDetail(tester, proposalState(testVersion2), declines: true);

      await tester.tap(find.text('Recusar proposta'));
      await tester.pumpAndSettle();

      verify(cubit.load).called(1);
      expect(find.byType(ProposalDetailPage), findsOneWidget);
    });

    testWidgets('giving up on declining reads nothing', (tester) async {
      await pumpDetail(tester, proposalState(testVersion2));

      await tester.tap(find.text('Recusar proposta'));
      await tester.pumpAndSettle();

      expect(calls, ['decline 2']);
      verifyNever(cubit.load);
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

  testWidgets('an old version is read-only and leads to the current one', (
    tester,
  ) async {
    await pumpDetail(tester, proposalState(testVersion1));

    expect(find.text('Versão antiga'), findsOneWidget);
    expect(
      find.text('O motorista já mandou a versão 2, por R\$${nbsp}300.'),
      findsOneWidget,
    );
    expect(find.text('Aceitar'), findsNothing);
    expect(find.text('Recusar proposta'), findsNothing);
    expect(find.textContaining('Responda até'), findsNothing);

    await tester.tap(find.text('Ver a versão atual'));

    verify(() => cubit.showVersion(testVersion2.token)).called(1);
  });

  group('an expired proposal', () {
    Proposal expiredWith(ProposalStatus status) => TestProposal(
      status: status,
      installmentAmountCents: 30000,
      totalAmountCents: 360000,
      validUntil: DateTime(2026, 10, 21, 12),
    );

    Future<void> pumpExpired(
      WidgetTester tester, {
      required ServiceRequestStatus requestStatus,
      ProposalStatus status = ProposalStatus.expired,
      String? conversationToken = 'conversation-carlos',
    }) {
      final proposal = expiredWith(status);
      return pumpDetail(
        tester,
        proposalState(
          proposal,
          versions: [proposal],
          request: TestClientServiceRequest(
            status: requestStatus,
            conversationToken: conversationToken,
            expiresAt: DateTime(2026, 10, 28, 12),
          ),
        ),
      );
    }

    Future<void> expectNoNewRequest(WidgetTester tester) async {
      expect(find.text('A proposta venceu'), findsOneWidget);
      expect(find.text('Resumo da proposta'), findsOneWidget);
      expect(find.text('Pedir nova proposta'), findsNothing);
      expect(find.text('Aceitar'), findsNothing);
      expect(find.text('Recusar proposta'), findsNothing);
      expect(
        find.widgetWithText(VanepPrimaryButton, 'Buscar outro motorista'),
        findsOneWidget,
      );

      await tester.tap(find.text('Buscar outro motorista'));
      await tester.tap(find.text('Conversar'));

      expect(calls, ['search', 'chat']);
    }

    testWidgets('that reopened the request waits for the same driver', (
      tester,
    ) async {
      await pumpExpired(tester, requestStatus: ServiceRequestStatus.open);

      expect(
        find.text(
          'Ela valia até 21/10. O motorista já pode mandar outra, até 28/10.',
        ),
        findsOneWidget,
      );
      await expectNoNewRequest(tester);
    });

    testWidgets('the API has not closed yet has no new deadline', (
      tester,
    ) async {
      await pumpExpired(
        tester,
        requestStatus: ServiceRequestStatus.answered,
        status: ProposalStatus.sent,
      );

      expect(
        find.text('Ela valia até 21/10. O motorista já pode mandar outra.'),
        findsOneWidget,
      );
      await expectNoNewRequest(tester);
    });

    testWidgets('without a conversation only looks for another driver', (
      tester,
    ) async {
      await pumpExpired(
        tester,
        requestStatus: ServiceRequestStatus.open,
        conversationToken: null,
      );

      expect(find.text('Buscar outro motorista'), findsOneWidget);
      expect(find.text('Conversar'), findsNothing);
    });

    testWidgets('of a closed request asks the same driver for another', (
      tester,
    ) async {
      await pumpExpired(tester, requestStatus: ServiceRequestStatus.expired);

      expect(
        find.text('Ela valia até 21/10. Peça outra com os mesmos dados.'),
        findsOneWidget,
      );
      expect(find.text('R\$${nbsp}3.600'), findsOneWidget);
      expect(find.text('1º fev a 17 dez 2027'), findsOneWidget);
      expect(find.text('Todo dia 10'), findsOneWidget);

      await tester.tap(find.text('Pedir nova proposta'));
      await tester.tap(find.text('Buscar outro motorista'));

      expect(calls, ['ask driver-carlos', 'search']);
    });
  });

  testWidgets('a request that ended unanswered keeps the proposal it had', (
    tester,
  ) async {
    final withdrawn = TestProposal(status: ProposalStatus.withdrawn);
    await pumpDetail(
      tester,
      proposalState(
        withdrawn,
        versions: [withdrawn],
        request: TestClientServiceRequest(status: ServiceRequestStatus.expired),
      ),
    );

    expect(find.text('Pedido expirado'), findsOneWidget);
    expect(find.text('Resumo da proposta'), findsOneWidget);
    await tester.tap(find.text('Pedir de novo'));

    expect(calls, ['ask driver-carlos']);
  });

  testWidgets('a declined proposal shows the reason and message given', (
    tester,
  ) async {
    final declined = TestProposal(
      status: ProposalStatus.declined,
      declineReason: ProposalDeclineReason.choseAnotherDriver,
      declineNote: 'Obrigada pela proposta.',
      updatedAt: DateTime(2026, 10, 13, 12),
    );
    await pumpDetail(
      tester,
      proposalState(
        declined,
        versions: [declined],
        request: TestClientServiceRequest(
          status: ServiceRequestStatus.withdrawn,
        ),
      ),
    );

    expect(find.text('Proposta recusada'), findsOneWidget);
    expect(find.text('Você recusou em 13/10.'), findsOneWidget);
    expect(find.text('Escolhi outra van'), findsOneWidget);
    expect(find.text('“Obrigada pela proposta.”'), findsOneWidget);
    expect(find.text('Pedir nova proposta'), findsOneWidget);
    expect(find.text('Aceitar'), findsNothing);
  });

  testWidgets('an accepted proposal leads to its contract', (tester) async {
    final accepted = TestProposal(
      status: ProposalStatus.accepted,
      contractToken: 'contract-1',
    );
    await pumpDetail(tester, proposalState(accepted, versions: [accepted]));

    expect(find.text('Proposta aceita'), findsOneWidget);
    expect(find.text('O contrato já está pronto.'), findsOneWidget);
    await tester.tap(find.text('Ver contrato'));

    expect(calls, ['contract contract-1']);
  });

  testWidgets('an accepted proposal without a contract has no link', (
    tester,
  ) async {
    final accepted = TestProposal(status: ProposalStatus.accepted);

    await pumpDetail(tester, proposalState(accepted, versions: [accepted]));

    expect(find.text('Proposta aceita'), findsOneWidget);
    expect(find.text('O contrato já está pronto.'), findsNothing);
    expect(find.text('Ver contrato'), findsNothing);
  });

  group('a proposal the request took down', () {
    final withdrawn = TestProposal(status: ProposalStatus.withdrawn);

    testWidgets('by a contract with another driver leads to the contracts', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        proposalState(
          withdrawn,
          versions: [withdrawn],
          request: TestClientServiceRequest(
            status: ServiceRequestStatus.withdrawn,
            withdrawalReason:
                ServiceRequestWithdrawalReason.contractedElsewhere,
          ),
        ),
      );

      expect(
        find.text('Contrato assinado com outro motorista'),
        findsOneWidget,
      );
      expect(find.text('Esta proposta foi encerrada.'), findsOneWidget);
      expect(find.text('Condições'), findsOneWidget);
      expect(find.text('Proposta encerrada'), findsOneWidget);

      await tester.tap(find.text('Ver contrato'));

      expect(calls, ['contracts']);
    });

    // The API closes the open proposal as declined, without a reason.
    testWidgets('by the family says it was cancelled', (tester) async {
      final closed = TestProposal(status: ProposalStatus.declined);
      await pumpDetail(
        tester,
        proposalState(
          closed,
          versions: [closed],
          request: TestClientServiceRequest(
            status: ServiceRequestStatus.withdrawn,
          ),
        ),
      );

      expect(find.text('Pedido cancelado'), findsOneWidget);
      expect(find.text('Proposta recusada'), findsNothing);
      expect(find.text('Resumo da proposta'), findsOneWidget);
    });

    testWidgets('by the driver shows why and the other proposals', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        proposalState(
          withdrawn,
          versions: [withdrawn],
          otherProposals: [testProposalForSiblings],
          request: TestClientServiceRequest(
            status: ServiceRequestStatus.declined,
            declineReason: RequestDeclineReason.cannotMeetPrice,
          ),
        ),
      );

      expect(find.text('Negociação encerrada'), findsOneWidget);
      expect(
        find.text('O motorista não consegue fazer esse valor'),
        findsOneWidget,
      );
      expect(find.text('Você ainda tem 1 proposta'), findsOneWidget);
    });
  });

  testWidgets('loading draws the blocks and a failure offers to try again', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      const ProposalDetailState(status: ProposalDetailStatus.loading),
    );
    expect(find.byType(DetailSkeleton), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pumpDetail(
      tester,
      const ProposalDetailState(status: ProposalDetailStatus.loadFailed),
    );
    expect(find.byType(VanepLoadFailedView), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));

    verify(cubit.load).called(1);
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
                      actions: recordedDetailActions(calls),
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
}
