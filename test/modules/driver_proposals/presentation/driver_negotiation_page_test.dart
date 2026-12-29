import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_shortcut_grid.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_negotiation_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const nbsp = '\u00a0';

const crowdedSeats = ShiftSeats(
  shift: OperationShift.afternoon,
  passengers: 14,
  capacity: 15,
  requested: 2,
);

const expiredSprinter = VanOption(
  van: sprinterVan,
  blockingIssues: [
    CredentialIssue(DocumentType.vehicleInspection, DocumentSituation.expired),
  ],
);

void main() {
  late MockDriverNegotiationCubit cubit;
  late MockOtherNegotiationsCubit others;
  late List<String> called;
  late List<ProposalComposerArguments> composed;
  final now = DateTime(2026, 10, 4, 9);

  setUpAll(
    () => registerFallbackValue(
      const ProposalDraft(serviceRequestToken: 'request'),
    ),
  );

  setUp(() {
    cubit = MockDriverNegotiationCubit();
    others = MockOtherNegotiationsCubit();
    called = [];
    composed = [];
    when(() => cubit.isClosed).thenReturn(false);
    when(() => cubit.load()).thenAnswer((_) async {});
    when(() => cubit.acceptAdjustments(any())).thenAnswer((_) async {});
    when(() => cubit.closeSent()).thenAnswer((_) async {});
    whenListen(
      others,
      const Stream<List<DriverServiceRequest>>.empty(),
      initialState: [adjustmentRequest],
    );
  });

  Future<void> record(String name) async => called.add(name);

  DriverNegotiationActions buildActions() => DriverNegotiationActions(
    onChat: (request) => record('chat'),
    onDecline: (request) async {
      called.add('decline');
      return RequestDeclineOutcome.declined;
    },
    onComposeProposal: (arguments) async {
      composed.add(arguments);
      return null;
    },
    onKeep: (request, proposal, keepLabel) async {
      called.add('keep: $keepLabel');
      return keptVersion;
    },
    onOpenContract: (token) => called.add('contract $token'),
    onOpenNegotiation: (token) => record('negotiation $token'),
    onOpenNegotiations: () => called.add('negotiations'),
    requirements: DriverRequirementActions(
      onRegisterVan: () => record('register van'),
      onOpenPersonalAddress: () => record('address'),
      onOpenDocuments: () => record('documents'),
      onOpenPersonalDocuments: () => record('personal documents'),
      onOpenVanDocuments: (van) => record('documents of ${van.model}'),
    ),
  );

  Future<void> pumpState(
    WidgetTester tester,
    DriverNegotiationState state, {
    Stream<DriverNegotiationState> stream = const Stream.empty(),
    double width = 390,
    bool settles = true,
  }) async {
    tester.view.physicalSize = Size(width, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(cubit, stream, initialState: state);
    await tester.pumpWidget(
      localizedHarness(
        MultiBlocProvider(
          providers: [
            BlocProvider<DriverNegotiationCubit>.value(value: cubit),
            BlocProvider<OtherNegotiationsCubit>.value(value: others),
          ],
          child: DriverNegotiationPage(
            actions: buildActions(),
            clock: () => now,
          ),
        ),
      ),
    );
    // The spinner of a send never settles.
    settles ? await tester.pumpAndSettle() : await tester.pump();
  }

  DriverNegotiationState readyWith(
    DriverServiceRequest request, {
    List<Proposal> versions = const [],
    List<VanOption>? vans,
  }) {
    return DriverNegotiationState(
      status: DriverNegotiationStatus.ready,
      detail: DriverNegotiationDetail(request: request, versions: versions),
      vans: vans,
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('a request', () {
    const vans = [
      VanOption(van: masterVan, seats: [afternoonSeats]),
      expiredSprinter,
    ];

    testWidgets('shows the van with its seats, the students and the request', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(
            items: newRequestForSiblings.items,
            notes: 'Aguardam na portaria.',
            expiresAt: DateTime(2026, 10, 17, 20, 14),
          ),
          vans: vans,
        ),
      );

      expect(find.text('Pedido'), findsNWidgets(2));
      expect(find.text('Theo e Alice'), findsOneWidget);
      expect(find.text('Master · JKL1A23'), findsOneWidget);
      expect(find.text('15 lugares  ·  Tarde: 3 vagas'), findsOneWidget);
      expect(find.text('Vagas suficientes'), findsOneWidget);
      expect(find.text('9 anos'), findsOneWidget);
      expect(find.text('Aguardam na portaria.'), findsOneWidget);
      expect(find.text('Responda até 17/10, às 20:14'), findsOneWidget);
    });

    testWidgets('says when the chosen van lacks seats', (tester) async {
      await pumpState(
        tester,
        readyWith(
          newRequestForSiblings,
          vans: const [
            VanOption(van: masterVan, seats: [crowdedSeats]),
          ],
        ),
      );

      expect(find.text('Vagas insuficientes'), findsOneWidget);
    });

    testWidgets('a blocked van leads to its documents', (tester) async {
      await pumpState(tester, readyWith(newRequestForSiblings, vans: vans));

      await tapText(tester, 'Master · JKL1A23');
      expect(find.text('Vistoria vencida'), findsOneWidget);
      await tapText(tester, 'Sprinter · ABC1D23');

      expect(called, ['documents of Sprinter']);
      verifyNever(() => cubit.chooseVan(any()));
    });

    testWidgets('composes suggesting the van it shows', (tester) async {
      await pumpState(tester, readyWith(newRequestForSiblings, vans: vans));

      await tapText(tester, 'Montar proposta');

      expect(composed, const [
        ProposalComposerArguments(
          requestToken: 'request-new',
          suggestedVehicleToken: 'van-master',
        ),
      ]);
    });

    testWidgets('composes with the van the driver chose', (tester) async {
      await pumpState(
        tester,
        readyWith(
          newRequestForSiblings,
          vans: vans,
        ).copyWith(chosenVanToken: 'van-master'),
      );

      await tapText(tester, 'Montar proposta');

      expect(composed.single.vehicleToken, 'van-master');
    });

    testWidgets('a blocked van is not taken to the composer', (tester) async {
      await pumpState(
        tester,
        readyWith(newRequestForSiblings, vans: const [expiredSprinter]),
      );

      await tapText(tester, 'Montar proposta');

      expect(composed.single.vehicleToken, isNull);
      expect(composed.single.suggestedVehicleToken, isNull);
    });

    testWidgets('declining and the chat are on the page', (tester) async {
      await pumpState(tester, readyWith(newRequestForSiblings, vans: vans));

      await tapText(tester, 'Recusar pedido');
      await tester.tap(find.byTooltip('Conversar'));

      await tester.pumpAndSettle();

      expect(called, ['decline', 'chat']);
      // The sheet is not another page, so its answer is read here.
      verify(() => cubit.load()).called(1);
    });

    testWidgets('without a van it asks for one and still shows the request', (
      tester,
    ) async {
      await pumpState(tester, readyWith(newRequestForSiblings, vans: const []));

      expect(find.text('Nenhuma van cadastrada'), findsOneWidget);
      expect(find.text('Montar proposta'), findsNothing);
      await tapText(tester, 'Cadastrar van');
      expect(called, ['register van']);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Responsável'), findsOneWidget);
      await tapText(tester, 'Recusar pedido');
      expect(called.last, 'decline');
      expect(find.text('Nenhuma van cadastrada'), findsOneWidget);
    });
  });

  group('a proposal waiting for the family', () {
    final request = TestDriverServiceRequest(
      token: 'request-1',
      status: ServiceRequestStatus.answered,
    );

    testWidgets('shows the price, the conditions and what comes next', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          request,
          versions: [
            TestProposal(
              message: 'Tenho lugar.',
              validUntil: DateTime(2026, 10, 9, 14),
            ),
          ],
        ),
      );

      expect(
        find.textContaining('R\$${nbsp}340', findRichText: true),
        findsWidgets,
      );
      expect(find.text('A família responde até 09/10'), findsOneWidget);
      expect(find.text('Tenho lugar.'), findsOneWidget);
      expect(find.text('Família responde'), findsOneWidget);
      expect(find.text('até 09/10'), findsOneWidget);
      expect(find.textContaining('Você recebe'), findsNothing);
    });

    testWidgets('a new version keeps the van of the one sent', (tester) async {
      // Read while the request was open, before the proposal went.
      await pumpState(
        tester,
        readyWith(
          request,
          versions: [TestProposal()],
          vans: const [VanOption(van: sprinterVan)],
        ),
      );

      await tapText(tester, 'Mudar proposta');

      expect(composed.single.vehicleToken, isNull);
      expect(composed.single.suggestedVehicleToken, isNull);
    });

    testWidgets('can be changed or ended', (tester) async {
      await pumpState(tester, readyWith(request, versions: [TestProposal()]));

      await tapText(tester, 'Mudar proposta');
      await tapText(tester, 'Encerrar negociação');

      expect(composed.single.previousProposalToken, 'proposal-v1');
      expect(composed.single.firstStep, ProposalComposerStep.review);
      expect(composed.single.appliesAdjustments, isFalse);
      expect(called, ['decline']);
    });

    testWidgets('a document of the driver holds it, and says how to solve', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          request,
          versions: [
            TestProposal(
              pendingCredentials: const [
                TestPendingCredential(DocumentType.criminalRecord),
              ],
            ),
          ],
        ),
      );

      expect(find.text('Certidão criminal pendente'), findsOneWidget);
      await tapText(tester, 'Ver documentos');
      expect(called, ['documents']);
    });

    testWidgets('a document in review only waits', (tester) async {
      await pumpState(
        tester,
        readyWith(
          request,
          versions: [
            TestProposal(
              pendingCredentials: const [
                TestPendingCredential(
                  DocumentType.vehicleInspection,
                  inReview: true,
                ),
              ],
            ),
          ],
        ),
      );

      expect(find.text('Vistoria em análise'), findsOneWidget);
      expect(find.text('Ver documentos'), findsNothing);
    });
  });

  group('an adjustment', () {
    final asked = DateTime(2026, 10, 3, 10);
    TestProposalAdjustment asking(
      ProposalAdjustmentSuggestion? suggestion, {
      String? note,
    }) => TestProposalAdjustment(
      createdAt: asked,
      suggestion: suggestion,
      note: note,
    );

    DriverNegotiationState askedFor(List<TestProposalAdjustment> adjustments) =>
        readyWith(
          TestDriverServiceRequest(
            token: 'request-adjust',
            status: ServiceRequestStatus.answered,
          ),
          versions: [
            TestProposal(
              serviceRequestToken: 'request-adjust',
              adjustments: adjustments,
            ),
          ],
        );
    const price = PriceSuggestion(installmentAmountCents: 30000);
    final weekWithoutWednesdayReturn = ScheduleSuggestion(
      students: [
        StudentWeekSuggestion(
          dependentToken: 'dep-theo',
          slots: [
            for (final slot in roundTripSlotsOn(weekdaysMondayToFriday))
              if (slot.weekday != Weekday.wednesday ||
                  slot.leg != RouteLeg.homebound)
                slot,
          ],
        ),
      ],
    );

    testWidgets('of price compares both and accepts after confirming', (
      tester,
    ) async {
      await pumpState(
        tester,
        askedFor([asking(price, note: 'Consegue fazer 300?')]),
      );

      expect(find.text('Sua proposta'), findsOneWidget);
      expect(find.text('Ajuste pedido'), findsNWidgets(2));
      expect(find.text('Consegue fazer 300?'), findsOneWidget);

      await tapText(tester, 'Aceitar R\$${nbsp}300');
      expect(find.text('Aceitar R\$${nbsp}300?'), findsOneWidget);
      expect(find.text('R\$${nbsp}300/mês · 12x'), findsOneWidget);
      await tapText(tester, 'Voltar');
      verifyNever(() => cubit.acceptAdjustments(any()));

      await tapText(tester, 'Aceitar R\$${nbsp}300');
      await tapText(tester, 'Aceitar');
      verify(() => cubit.acceptAdjustments(any())).called(1);
    });

    testWidgets('can be answered with another price or by keeping', (
      tester,
    ) async {
      await pumpState(tester, askedFor([asking(price)]));

      await tapText(tester, 'Propor outro valor');
      expect(composed.single.firstStep, ProposalComposerStep.price);
      expect(composed.single.previousProposalToken, 'proposal-v1');

      await tapText(tester, 'Manter R\$${nbsp}340');
      expect(called, ['keep: Manter R\$${nbsp}340']);
      verify(() => cubit.showKept(keptVersion)).called(1);

      await tapText(tester, 'Conversar');
      await tapText(tester, 'Encerrar negociação');
      expect(called.skip(1), ['chat', 'decline']);
    });

    testWidgets('nothing else goes while accepting', (tester) async {
      await pumpState(
        tester,
        askedFor([asking(price)]).copyWith(isAccepting: true),
        settles: false,
      );

      for (final label in [
        'Manter R\$${nbsp}340',
        'Propor outro valor',
        'Encerrar negociação',
      ]) {
        await tester.tap(find.text(label), warnIfMissed: false);
        await tester.pump();
      }

      expect(called, isEmpty);
      expect(composed, isEmpty);
      expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
    });

    testWidgets('shows the whole proposal to read', (tester) async {
      await pumpState(tester, askedFor([asking(price)]));

      await tapText(tester, 'Ver proposta');

      expect(find.text('Condições'), findsOneWidget);
      expect(find.text('Mudar proposta'), findsNothing);
      expect(find.text('Encerrar negociação'), findsNothing);
    });

    testWidgets('of installments shows what each count costs a month', (
      tester,
    ) async {
      await pumpState(
        tester,
        askedFor([asking(const InstallmentsSuggestion(installments: 10))]),
      );

      expect(find.text('Em 12x'), findsOneWidget);
      expect(find.text('R\$${nbsp}340/mês'), findsOneWidget);
      expect(find.text('Em 10x'), findsOneWidget);
      expect(find.text('R\$${nbsp}408/mês'), findsOneWidget);
      expect(find.text('Aceitar 10x'), findsOneWidget);
      expect(find.text('Mudar parcelas'), findsOneWidget);
    });

    testWidgets('of days opens the days step', (tester) async {
      await pumpState(tester, askedFor([asking(weekWithoutWednesdayReturn)]));

      expect(find.text('Quarta'), findsOneWidget);
      expect(find.text('Ida e volta'), findsOneWidget);
      expect(find.text('Só ida'), findsOneWidget);
      expect(find.text('Aceitar os novos dias'), findsOneWidget);
      expect(find.text('Manter os dias'), findsOneWidget);

      await tapText(tester, 'Propor outros dias');
      expect(composed.single.firstStep, ProposalComposerStep.schedule);
    });

    testWidgets('of period names only the date that changed', (tester) async {
      await pumpState(
        tester,
        askedFor([
          asking(
            PeriodSuggestion(
              startsOn: TestProposal().startsOn,
              endsOn: DateTime(2027, 11, 30),
            ),
          ),
        ]),
      );

      expect(find.text('Fim do contrato'), findsOneWidget);
      expect(find.text('Início do contrato'), findsNothing);
      expect(find.text('Aceitar 30 nov'), findsOneWidget);
      expect(find.text('Manter 17 dez'), findsOneWidget);

      await tapText(tester, 'Propor outra data');
      expect(composed.single.firstStep, ProposalComposerStep.conditions);
    });

    testWidgets('several are all shown and accepted together', (tester) async {
      await pumpState(
        tester,
        askedFor([asking(price), asking(weekWithoutWednesdayReturn)]),
      );

      expect(find.text('Valor'), findsOneWidget);
      expect(find.text('Dias e horários'), findsOneWidget);
      expect(find.text('Aceitar os ajustes'), findsOneWidget);
      expect(find.text('Manter proposta'), findsOneWidget);
      expect(find.text('Mudar proposta'), findsOneWidget);
    });

    testWidgets('with only a message there is nothing to accept', (
      tester,
    ) async {
      await pumpState(
        tester,
        askedFor([asking(null, note: 'Dá para esperar 10 minutos?')]),
      );

      expect(find.text('Dá para esperar 10 minutos?'), findsOneWidget);
      expect(find.textContaining('Aceitar'), findsNothing);
      expect(find.byType(VanepBottomBar), findsNothing);
      expect(
        tester
            .widget<VanepShortcutGrid>(find.byType(VanepShortcutGrid))
            .shortcuts
            .map((shortcut) => shortcut.label),
        ['Mudar proposta', 'Manter proposta', 'Ver proposta', 'Conversar'],
      );

      await tapText(tester, 'Mudar proposta');
      expect(composed.single.firstStep, ProposalComposerStep.review);
    });

    testWidgets('one that cannot go as it is opens the composer with it', (
      tester,
    ) async {
      final state = askedFor([asking(price)]);
      await pumpState(
        tester,
        state,
        stream: Stream.value(state.copyWith(needsReviewToAccept: true)),
      );

      expect(composed.single.appliesAdjustments, isTrue);
      expect(composed.single.firstStep, ProposalComposerStep.review);
    });

    testWidgets('once accepted, the sent page takes the place', (tester) async {
      await pumpState(
        tester,
        askedFor([asking(price)])
            .copyWith(sentProposal: TestProposal(createdAt: now)),
      );

      expect(find.text('Proposta enviada!'), findsOneWidget);
      await tapText(tester, 'Ver negociações');
      await tester.tap(find.byIcon(Icons.close));

      expect(called, ['negotiations']);
      verify(() => cubit.closeSent()).called(1);
    });
  });

  group('the end', () {
    testWidgets('accepted leads to the contract', (tester) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(status: ServiceRequestStatus.converted),
          versions: [
            TestProposal(
              status: ProposalStatus.accepted,
              contractToken: 'contract-1',
            ),
          ],
        ),
      );

      expect(find.text('Proposta aceita'), findsOneWidget);
      expect(
        find.text('A família assina primeiro. Depois é a sua vez.'),
        findsOneWidget,
      );
      await tapText(tester, 'Ver contrato');
      expect(called, ['contract contract-1']);
    });

    testWidgets('an expired proposal can be sent again in time', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(expiresAt: DateTime(2026, 10, 12, 20)),
          versions: [
            TestProposal(
              status: ProposalStatus.expired,
              validUntil: DateTime(2026, 10, 3, 14),
            ),
          ],
        ),
      );

      expect(
        find.text(
          'A família não respondeu até 03/10.\n'
          'Você pode mandar outra até 12/10.',
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Mandar nova versão');
      expect(composed.single.previousProposalToken, 'proposal-v1');
      expect(composed.single.firstStep, ProposalComposerStep.review);
    });

    testWidgets('an expired proposal of an expired request only leads back', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(
            status: ServiceRequestStatus.expired,
            expiresAt: DateTime(2026, 10, 3),
          ),
          versions: [TestProposal(status: ProposalStatus.expired)],
        ),
      );

      expect(find.text('Mandar nova versão'), findsNothing);
      await tapText(tester, 'Ver negociações');
      expect(called, ['negotiations']);
    });

    testWidgets('a declined proposal says why, in the words of the family', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(status: ServiceRequestStatus.withdrawn),
          versions: [
            TestProposal(
              status: ProposalStatus.declined,
              declineReason: ProposalDeclineReason.priceTooHigh,
              declineNote: 'Passou do nosso limite.',
            ),
          ],
        ),
      );

      expect(find.text('Proposta recusada'), findsOneWidget);
      expect(find.text('Valor acima do esperado'), findsOneWidget);
      expect(find.text('“Passou do nosso limite.”'), findsOneWidget);
      expect(find.text('Resumo da proposta'), findsOneWidget);
    });

    testWidgets('a request the driver declined shows the others waiting', (
      tester,
    ) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(
            status: ServiceRequestStatus.declined,
            declineReason: RequestDeclineReason.noSeats,
            declineNote: 'A van está cheia.',
          ),
        ),
      );

      expect(find.text('Pedido recusado'), findsOneWidget);
      expect(find.text('Não tenho vaga'), findsOneWidget);
      expect(find.text('“A van está cheia.”'), findsOneWidget);
      expect(find.text('Você ainda tem 1 pendente'), findsOneWidget);

      await tapText(tester, 'Joana · Ajuste pedido');
      expect(called, ['negotiation request-adjust']);
    });

    testWidgets('a negotiation the driver ended says ended', (tester) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(
            status: ServiceRequestStatus.declined,
            declineReason: RequestDeclineReason.noSeats,
          ),
          versions: [TestProposal(status: ProposalStatus.withdrawn)],
        ),
      );

      expect(find.text('Negociação encerrada'), findsOneWidget);
      expect(find.text('Não tenho mais vaga'), findsOneWidget);
    });

    testWidgets('an expired request says until when it was', (tester) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(
            status: ServiceRequestStatus.expired,
            expiresAt: DateTime(2026, 10, 3, 20, 14),
          ),
        ),
      );

      expect(find.text('Pedido expirado'), findsOneWidget);
      expect(find.text('O prazo terminou em 03/10, às 20:14.'), findsOneWidget);
    });

    testWidgets('a family that closed elsewhere or gave up', (tester) async {
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(
            status: ServiceRequestStatus.withdrawn,
            withdrawalReason:
                ServiceRequestWithdrawalReason.contractedElsewhere,
          ),
          versions: [TestProposal(status: ProposalStatus.withdrawn)],
        ),
      );
      expect(find.text('Proposta encerrada'), findsOneWidget);
      expect(find.text('A família fechou com outro motorista'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await pumpState(
        tester,
        readyWith(
          TestDriverServiceRequest(status: ServiceRequestStatus.withdrawn),
        ),
      );
      expect(find.text('Pedido cancelado'), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('a failure offers to try again', (tester) async {
      await pumpState(
        tester,
        const DriverNegotiationState(
          status: DriverNegotiationStatus.loadFailed,
        ),
      );

      expect(find.byType(VanepLoadFailedView), findsOneWidget);
      await tapText(tester, 'Tentar novamente');
      verify(() => cubit.load()).called(1);
    });

    testWidgets('an outdated answer is told and read again', (tester) async {
      final state = readyWith(newRequestForSiblings, vans: const []);
      await pumpState(
        tester,
        state,
        stream: Stream.value(
          state.copyWith(
            actionFailure: const NegotiationConflictFailure(
              detail: 'O pedido não está mais aberto.',
            ),
          ),
        ),
      );

      expect(find.text('O pedido não está mais aberto.'), findsOneWidget);
      verify(() => cubit.load()).called(1);
    });
  });
}
