import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_proposal_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_proposal_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_proposal_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_service_request_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_service_request_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_proposal_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_service_request_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const nbsp = '\u00a0';

void main() {
  late List<String> calls;
  RequestDeclineOutcome? declineOutcome;
  ProposalComposerOutcome? composeOutcome;
  Proposal? keptResult;

  final requestWithNotes = TestDriverServiceRequest(
    token: 'request-new',
    notes: 'A Alice sai mais cedo às sextas.',
    createdAt: DateTime(2026, 10, 1, 8),
    items: newRequestForSiblings.items,
  );

  DriverNegotiationActions actions() => DriverNegotiationActions(
    onChat: (DriverServiceRequest request) async =>
        calls.add('chat ${request.conversationToken}'),
    onDecline: (DriverServiceRequest request) async {
      calls.add('decline ${request.token}');
      return declineOutcome;
    },
    onComposeProposal: (request, previousVersion) async {
      calls.add('compose ${previousVersion?.version}');
      return composeOutcome;
    },
    onOpenContract: (contractToken) => calls.add('contract $contractToken'),
    onKeepCurrent: (request, proposal) async {
      calls.add('keep ${proposal.version}');
      return keptResult;
    },
    onOpenNegotiations: () => calls.add('negotiations'),
  );

  setUp(() {
    calls = [];
    declineOutcome = null;
    composeOutcome = null;
    keptResult = null;
  });

  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget pushedFrom(Widget page) {
    return Builder(
      builder: (context) => TextButton(
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<bool>(builder: (_) => page)),
        child: const Text('abrir'),
      ),
    );
  }

  group('DriverServiceRequestPage', () {
    late MockDriverServiceRequestCubit cubit;

    setUp(() {
      cubit = MockDriverServiceRequestCubit();
      when(() => cubit.load()).thenAnswer((_) async {});
    });

    Future<void> pumpRequest(
      WidgetTester tester,
      DriverServiceRequest request, {
      List<ShiftSeats> seats = const [],
    }) async {
      useTallScreen(tester);
      whenListen(
        cubit,
        const Stream<DriverServiceRequestState>.empty(),
        initialState: DriverServiceRequestState(
          status: DriverServiceRequestStatus.ready,
          request: request,
          seats: seats,
        ),
      );
      await tester.pumpWidget(
        localizedHarness(
          pushedFrom(
            BlocProvider<DriverServiceRequestCubit>.value(
              value: cubit,
              child: DriverServiceRequestPage(
                actions: actions(),
                clock: () => DateTime(2026, 10, 2, 9),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the students by first name and age', (tester) async {
      await pumpRequest(tester, requestWithNotes);

      expect(find.text('Maria'), findsNWidgets(2));
      expect(find.text('PEDIDO NOVO'), findsOneWidget);
      expect(find.text('Expira em 2 dias'), findsOneWidget);
      expect(find.text('Theo'), findsOneWidget);
      expect(find.text('9 anos'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('7 anos'), findsOneWidget);
      expect(find.textContaining('Colégio Delta'), findsNothing);
    });

    testWidgets('the route and the days move to the student detail', (
      tester,
    ) async {
      await pumpRequest(tester, requestWithNotes);

      expect(find.text('Trajeto'), findsNothing);
      expect(find.text('Dias e trechos'), findsNothing);
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('A partir de'), findsOneWidget);
      expect(find.text('Prazo de resposta'), findsNothing);
      expect(find.text('Mensagem da família'), findsOneWidget);
      expect(find.text('“A Alice sai mais cedo às sextas.”'), findsOneWidget);
    });

    testWidgets('a student opens the detail with the neighborhood only', (
      tester,
    ) async {
      await pumpRequest(
        tester,
        TestDriverServiceRequest(
          clientFirstName: 'Maria',
          items: [TestDriverRequestItem(days: wednesdayOutboundOnly)],
        ),
      );

      await tester.tap(find.text('Theo'));
      await tester.pumpAndSettle();

      expect(find.text('Pedido de Maria'), findsOneWidget);
      expect(find.text('Colégio Delta'), findsOneWidget);
      expect(find.text('Taguatinga'), findsOneWidget);
      expect(
        find.text('Nome completo e endereço completo só depois do aceite.'),
        findsOneWidget,
      );
      expect(find.text('Dias e trechos'), findsOneWidget);
      Finder legOf<T extends Widget>(RouteLeg leg) => find.byWidgetPredicate(
        (widget) => switch (widget) {
          VanepStudentLegChip(:final dayName, leg: final chipLeg) ||
          VanepStudentNoLeg(
            :final dayName,
            leg: final chipLeg,
          ) => widget is T && dayName == 'Quarta' && chipLeg == leg,
          _ => false,
        },
      );
      expect(legOf<VanepStudentLegChip>(RouteLeg.outbound), findsOneWidget);
      expect(legOf<VanepStudentNoLeg>(RouteLeg.homebound), findsOneWidget);
    });

    testWidgets('chat opens the conversation of the request', (tester) async {
      await pumpRequest(tester, requestWithNotes);

      await tester.tap(find.byTooltip('Conversar'));

      expect(calls, ['chat conversation-1']);
    });

    testWidgets('an open request offers decline and build proposal', (
      tester,
    ) async {
      await pumpRequest(tester, requestWithNotes);

      expect(find.text('Recusar pedido'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VanepBottomBar),
          matching: find.text('Montar proposta'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(VanepBottomBar),
          matching: find.text('Recusar pedido'),
        ),
        findsNothing,
      );
    });

    testWidgets('a declined request goes back to the list', (tester) async {
      declineOutcome = RequestDeclineOutcome.declined;
      await pumpRequest(tester, requestWithNotes);

      await tester.tap(find.text('Recusar pedido'));
      await tester.pumpAndSettle();

      expect(calls, ['decline request-new']);
      expect(find.text('abrir'), findsOneWidget);
    });

    testWidgets('an outdated decline reloads the request', (tester) async {
      declineOutcome = RequestDeclineOutcome.outdated;
      await pumpRequest(tester, requestWithNotes);

      await tester.tap(find.text('Recusar pedido'));
      await tester.pumpAndSettle();

      verify(() => cubit.load()).called(1);
    });

    testWidgets('a sent proposal goes back to the list', (tester) async {
      composeOutcome = ProposalComposerOutcome.sent;
      await pumpRequest(tester, requestWithNotes);

      await tester.tap(find.text('Montar proposta'));
      await tester.pumpAndSettle();

      expect(calls, ['compose null']);
      expect(find.text('abrir'), findsOneWidget);
    });

    testWidgets('with several vans each one gets its own seats', (
      tester,
    ) async {
      await pumpRequest(
        tester,
        requestWithNotes,
        seats: const [
          ShiftSeats(
            shift: OperationShift.afternoon,
            passengers: 12,
            capacity: 15,
            requested: 2,
            van: masterVan,
          ),
          ShiftSeats(
            shift: OperationShift.afternoon,
            passengers: 5,
            capacity: 18,
            requested: 2,
            van: sprinterVan,
          ),
        ],
      );

      expect(find.text('Master · JKL1A23'), findsOneWidget);
      expect(find.text('Sprinter · ABC1D23'), findsOneWidget);
      expect(find.text('Ocupação · Tarde'), findsNWidgets(2));
      expect(find.text('12 de 15 · 3 vagas'), findsOneWidget);
      expect(find.text('5 de 18 · 13 vagas'), findsOneWidget);
    });

    testWidgets('shows the van seats of an open request', (tester) async {
      await pumpRequest(
        tester,
        requestWithNotes,
        seats: const [afternoonSeats],
      );

      expect(find.text('Ocupação · Tarde'), findsOneWidget);
      expect(find.text('12 de 15 · 3 vagas'), findsOneWidget);
      expect(find.textContaining('aceite'), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Tarde: 12 de 15 lugares ocupados, 2 deste pedido',
        ),
        findsOneWidget,
      );
      final segments = find.descendant(
        of: find.byType(DriverSeatsMeter),
        matching: find.byType(ColoredBox),
      );
      expect(segments, findsNWidgets(3));
      for (final segment in segments.evaluate()) {
        expect(segment.size!.height, 10);
      }
    });

    testWidgets('a request over the van capacity warns about it', (
      tester,
    ) async {
      await pumpRequest(
        tester,
        requestWithNotes,
        seats: const [
          ShiftSeats(
            shift: OperationShift.afternoon,
            passengers: 14,
            capacity: 15,
            requested: 2,
          ),
        ],
      );

      expect(find.text('Acima da lotação: 16 de 15'), findsOneWidget);
    });

    testWidgets('without the projection only the current seats show', (
      tester,
    ) async {
      await pumpRequest(
        tester,
        requestWithNotes,
        seats: const [
          ShiftSeats(
            shift: OperationShift.afternoon,
            passengers: 12,
            capacity: 15,
            requested: null,
          ),
        ],
      );

      expect(find.text('Ocupação · Tarde'), findsOneWidget);
      expect(find.textContaining('12 de 15'), findsOneWidget);
      expect(find.textContaining('lotação'), findsNothing);
    });

    testWidgets('a full van says lotada, not one vacancy', (tester) async {
      await pumpRequest(
        tester,
        requestWithNotes,
        seats: const [
          ShiftSeats(
            shift: OperationShift.afternoon,
            passengers: 15,
            capacity: 15,
            requested: 0,
          ),
        ],
      );

      expect(find.text('15 de 15 · lotada'), findsOneWidget);
      expect(find.textContaining('vaga'), findsNothing);
    });

    testWidgets('without seats the section is hidden', (tester) async {
      await pumpRequest(tester, requestWithNotes);

      expect(find.textContaining('Ocupação'), findsNothing);
    });

    testWidgets('an answered request has no footer', (tester) async {
      await pumpRequest(
        tester,
        TestDriverServiceRequest(status: ServiceRequestStatus.answered),
      );

      expect(find.text('Montar proposta'), findsNothing);
      expect(find.text('Recusar pedido'), findsNothing);
      expect(find.text('PEDIDO NOVO'), findsNothing);
    });
    testWidgets('a request cancelled by the family shows cancellation on request page', (
      tester,
    ) async {
      await pumpRequest(tester, cancelledByFamilyRequest);

      expect(find.text('PEDIDO CANCELADO'), findsOneWidget);
      expect(find.text('Pedido cancelado pela família'), findsOneWidget);

      await tester.tap(find.text('Ver negociações'));

      expect(calls, ['negotiations']);
    });
  });

  group('DriverProposalPage', () {
    late MockDriverProposalCubit cubit;

    setUp(() {
      cubit = MockDriverProposalCubit();
      when(() => cubit.load()).thenAnswer((_) async {});
    });

    Future<void> pumpProposal(
      WidgetTester tester,
      DriverProposalDetail detail,
    ) async {
      useTallScreen(tester);
      whenListen(
        cubit,
        const Stream<DriverProposalState>.empty(),
        initialState: DriverProposalState(
          status: DriverProposalStatus.ready,
          detail: detail,
        ),
      );
      await tester.pumpWidget(
        localizedHarness(
          pushedFrom(
            BlocProvider<DriverProposalCubit>.value(
              value: cubit,
              child: DriverProposalPage(
                actions: actions(),
                clock: () => DateTime(2026, 10, 4, 9),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    final adjustment = DriverProposalDetail(
      request: adjustmentRequest,
      proposal: versionWithAdjustment,
      versions: [versionWithAdjustment],
    );

    DriverProposalDetail adjustmentOf(TestProposalAdjustment request) {
      final proposal = TestProposal(
        serviceRequestToken: 'request-adjust',
        adjustments: [request],
      );
      return DriverProposalDetail(
        request: adjustmentRequest,
        proposal: proposal,
        versions: [proposal],
      );
    }

    testWidgets('the adjustment card names the subject, the time and note', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        adjustmentOf(
          TestProposalAdjustment(
            createdAt: DateTime(2026, 10, 4, 8, 40),
            note: 'Consegue um pouco menos?',
          ),
        ),
      );

      expect(find.text('Ajuste solicitado'), findsOneWidget);
      expect(find.text('AJUSTE SOLICITADO · VALOR'), findsOneWidget);
      expect(find.text('hoje, 8h40'), findsOneWidget);
      expect(find.text('Consegue um pouco menos?'), findsOneWidget);
      expect(find.text('Pedido de ajuste'), findsNothing);
      expect(find.text('Assunto'), findsNothing);
      expect(find.textContaining('Enviado em'), findsNothing);
    });

    testWidgets('the student row replaces the days and the pickup', (
      tester,
    ) async {
      await pumpProposal(tester, adjustment);

      expect(find.text('Aluno'), findsOneWidget);
      expect(find.text('Theo'), findsOneWidget);
      expect(find.text('Dias e trechos'), findsNothing);
      expect(find.text('Embarque'), findsNothing);
    });

    testWidgets('a suggested price is compared with the open version', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpProposal(tester, adjustment);

      expect(find.text('Versão 1'), findsWidgets);
      expect(find.text('R\$\u00a0340'), findsOneWidget);
      expect(find.text('Sugerido'), findsOneWidget);
      expect(find.text('R\$ 290'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('De R\\\$\u00a0340 para R\\\$ 290')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a schedule suggestion is shown without a comparison', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        adjustmentOf(
          TestProposalAdjustment(
            createdAt: DateTime(2026, 10, 3, 18, 5),
            field: ProposalAdjustmentField.schedule,
            suggestedValue: 'Ida às 6h50',
          ),
        ),
      );

      expect(find.text('AJUSTE SOLICITADO · DIAS E HORÁRIOS'), findsOneWidget);
      expect(find.text('ontem, 18h05'), findsOneWidget);
      expect(find.text('Sugerido'), findsOneWidget);
      expect(find.text('Ida às 6h50'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
    });

    testWidgets('without a suggested value only the subject and note show', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        adjustmentOf(
          TestProposalAdjustment(
            createdAt: DateTime(2026, 9, 30, 7),
            field: ProposalAdjustmentField.installments,
            suggestedValue: null,
            note: 'Dá para fazer em mais vezes?',
          ),
        ),
      );

      expect(find.text('AJUSTE SOLICITADO · PARCELAS'), findsOneWidget);
      expect(find.text('30/09, 7h00'), findsOneWidget);
      expect(find.text('Dá para fazer em mais vezes?'), findsOneWidget);
      expect(find.text('Sugerido'), findsNothing);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
    });

    testWidgets('the version card shows the monthly price and the total', (
      tester,
    ) async {
      await pumpProposal(tester, adjustment);

      expect(
        find.text('R\$${nbsp}340/mês · 12x', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('R\$${nbsp}4.080'), findsOneWidget);
      expect(find.textContaining('no total'), findsNothing);
    });

    testWidgets('the version is marked with the blue dot, never the word', (
      tester,
    ) async {
      await pumpProposal(tester, adjustment);

      expect(find.text('Versão 1'), findsWidgets);
      expect(find.byType(VanepCurrentDot), findsWidgets);
      expect(find.textContaining('Atual'), findsNothing);
      expect(
        find.text('Uma nova versão substitui a anterior.'),
        findsOneWidget,
      );
      expect(find.text('Histórico'), findsOneWidget);
    });

    testWidgets('keep current swaps in the kept version and reloads', (
      tester,
    ) async {
      keptResult = keptVersion;
      when(() => cubit.isClosed).thenReturn(false);
      await pumpProposal(tester, adjustment);

      expect(find.textContaining('sem mudar a proposta'), findsOneWidget);
      await tester.tap(find.text('Manter atual'));
      await tester.pump();

      expect(calls, ['keep 1']);
      verify(() => cubit.showKept(keptVersion)).called(1);
      verify(() => cubit.load()).called(1);
    });

    testWidgets('closing the keep sheet changes nothing on screen', (
      tester,
    ) async {
      when(() => cubit.isClosed).thenReturn(false);
      await pumpProposal(tester, adjustment);

      await tester.tap(find.text('Manter atual'));
      await tester.pump();

      verifyNever(() => cubit.showKept(keptVersion));
    });

    testWidgets('there are no earnings', (tester) async {
      await pumpProposal(tester, adjustment);

      expect(find.textContaining('receberia'), findsNothing);
    });

    testWidgets('new version opens the composer with the open version', (
      tester,
    ) async {
      await pumpProposal(tester, adjustment);

      await tester.tap(find.text('Nova versão'));
      await tester.pumpAndSettle();

      expect(calls, ['compose 1']);
    });

    testWidgets('end negotiation declines the request', (tester) async {
      await pumpProposal(tester, adjustment);

      await tester.tap(find.text('Encerrar negociação'));
      await tester.pumpAndSettle();

      expect(calls, ['decline request-adjust']);
    });

    testWidgets('see full proposal opens it read only', (tester) async {
      await pumpProposal(tester, adjustment);

      await tester.tap(find.text('Ver proposta completa'));
      await tester.pumpAndSettle();

      expect(find.text('Proposta'), findsOneWidget);
      expect(find.text('Condições'), findsOneWidget);
      expect(find.text('Nova versão'), findsNothing);
    });

    testWidgets('a proposal waiting for the family has no actions', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        DriverProposalDetail(
          request: awaitingRequest,
          proposal: TestProposal(message: 'Saio às 6h30.'),
          versions: [TestProposal()],
        ),
      );

      expect(find.text('Proposta'), findsOneWidget);
      expect(find.text('Theo'), findsOneWidget);
      expect(find.text('Horários'), findsNothing);
      expect(find.text('Saio às 6h30.'), findsOneWidget);
      expect(find.text('Recusar'), findsNothing);
      expect(find.text('Nova versão'), findsNothing);
      expect(find.text('Manter atual'), findsNothing);
      expect(find.text('Aceitar'), findsNothing);
    });

    testWidgets('a proposal the family accepted opens its contract', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        DriverProposalDetail(
          request: awaitingRequest,
          proposal: TestProposal(
            status: ProposalStatus.accepted,
            contractToken: 'contract-1',
          ),
        ),
      );

      await tester.tap(find.text('Ver contrato'));

      expect(calls, ['contract contract-1']);
    });

    testWidgets('an accepted proposal without a contract has no link', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        DriverProposalDetail(
          request: awaitingRequest,
          proposal: TestProposal(status: ProposalStatus.accepted),
        ),
      );

      expect(find.text('Ver contrato'), findsNothing);
    });

    testWidgets('the read only proposal names students by first name', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        DriverProposalDetail(
          request: awaitingRequest,
          proposal: TestProposal(),
        ),
      );

      expect(find.text('Theo'), findsOneWidget);
      expect(find.textContaining('Souza'), findsNothing);
    });

    testWidgets('chat opens the conversation of the request', (tester) async {
      await pumpProposal(tester, adjustment);

      await tester.tap(find.byTooltip('Conversar'));

      expect(calls, ['chat conversation-1']);
    });

    testWidgets('a request withdrawn for another contract shows closure and action', (
      tester,
    ) async {
      await pumpProposal(
        tester,
        DriverProposalDetail(
          request: contractedElsewhereRequest,
          proposal: TestProposal(status: ProposalStatus.withdrawn),
        ),
      );

      expect(find.text('PEDIDO ENCERRADO'), findsOneWidget);
      expect(find.text('A família contratou outro motorista'), findsOneWidget);
      expect(find.text('Encerrada'), findsOneWidget);

      await tester.tap(find.text('Ver negociações'));

      expect(calls, ['negotiations']);
    });
  });
}
