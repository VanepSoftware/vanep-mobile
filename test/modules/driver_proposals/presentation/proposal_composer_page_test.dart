import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/proposal_composer_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_conditions_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

import '../../../core/ui/localized_harness.dart';
import '../../driver_documents/driver_documents_fixture.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const nbsp = '\u00a0';

void main() {
  late MockProposalComposerCubit cubit;
  late List<String> called;
  late List<Object?> results;
  final today = DateTime(2026, 10, 2);
  final untouched = ProposalDraft.fromRequest(newRequestForSiblings);

  setUpAll(() => registerFallbackValue(ProposalAdjustmentPolicy.none));

  setUp(() {
    cubit = MockProposalComposerCubit();
    called = [];
    results = [];
    when(() => cubit.isClosed).thenReturn(false);
    when(
      () => cubit.arguments,
    ).thenReturn(const ProposalComposerArguments(requestToken: 'request-new'));
    when(() => cubit.load()).thenAnswer((_) async {});
    when(() => cubit.send()).thenAnswer((_) async {});
    when(() => cubit.refreshVans()).thenAnswer((_) async {});
    when(() => cubit.refreshCompliance()).thenAnswer((_) async {});
    when(() => cubit.refreshPersonalAddress()).thenAnswer((_) async {});
    when(() => cubit.goBack()).thenReturn(true);
  });

  Future<void> record(String name) async => called.add(name);

  Future<void> pumpState(
    WidgetTester tester,
    ProposalComposerState state, {
    Stream<ProposalComposerState> stream = const Stream.empty(),
  }) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(cubit, stream, initialState: state);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await Navigator.of(context).push(
                  MaterialPageRoute<ProposalComposerOutcome>(
                    builder: (_) => BlocProvider<ProposalComposerCubit>.value(
                      value: cubit,
                      child: ProposalComposerPage(
                        requirements: DriverRequirementActions(
                          onRegisterVan: () => record('register van'),
                          onOpenPersonalAddress: () => record('address'),
                          onOpenDocuments: () => record('documents'),
                          onOpenPersonalDocuments: () =>
                              record('personal documents'),
                          onOpenVanDocuments: (van) =>
                              record('documents of ${van.model}'),
                        ),
                        onOpenNegotiations: () => called.add('negotiations'),
                        clock: () => driverNow,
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
  }

  ProposalComposerState stateAt(
    ProposalComposerStep step, {
    ProposalComposerSetup? setup,
  }) {
    return ProposalComposerState(
      today: today,
      status: ProposalComposerStatus.ready,
      setup: setup ?? composerSetupOf(),
      visitedSteps: [step],
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  VoidCallback? primaryActionOf(WidgetTester tester, String label) => tester
      .widget<VanepPrimaryButton>(
        find.widgetWithText(VanepPrimaryButton, label),
      )
      .onPressed;

  group('values', () {
    testWidgets('one price for all, with the total of the contract', (
      tester,
    ) async {
      await pumpState(tester, stateAt(ProposalComposerStep.price));

      expect(find.text('Quanto você cobra?'), findsOneWidget);
      expect(find.text('Por mês, para os 2 alunos juntos.'), findsOneWidget);
      expect(find.text('Total do contrato'), findsOneWidget);
      expect(find.text('R\$${nbsp}4.080'), findsOneWidget);
      expect(find.textContaining('Você recebe'), findsNothing);

      await tester.enterText(find.byType(TextField), '360');
      verify(() => cubit.changeMonthlyAmount(any())).called(1);
      await tapText(tester, 'Continuar');
      verify(() => cubit.goForward()).called(1);
    });

    testWidgets('without a price it cannot go on', (tester) async {
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.price,
          setup: composerSetupOf(draft: untouched),
        ),
      );

      expect(
        find.text('Preencha o valor para ver o total do contrato.'),
        findsOneWidget,
      );
      expect(primaryActionOf(tester, 'Continuar'), isNull);
    });

    testWidgets('a new version reminds what the family asked', (tester) async {
      when(() => cubit.arguments).thenReturn(
        const ProposalComposerArguments(
          requestToken: 'request-new',
          previousProposalToken: 'proposal-v1',
        ),
      );
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.price,
          setup: composerSetupOf(
            request: adjustmentRequest,
            previousVersion: TestProposal(
              serviceRequestToken: 'request-adjust',
              adjustments: [
                TestProposalAdjustment(
                  createdAt: driverNow,
                  suggestion: const PriceSuggestion(
                    installmentAmountCents: 30000,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Nova versão'), findsOneWidget);
      expect(find.text('A família pediu R\$${nbsp}300'), findsOneWidget);
      expect(find.text('Sua proposta é de R\$${nbsp}340.'), findsOneWidget);
      expect(find.text('Revisar nova versão'), findsOneWidget);
    });
  });

  testWidgets('the schedule tells whose time is missing', (tester) async {
    await pumpState(
      tester,
      stateAt(
        ProposalComposerStep.schedule,
        setup: composerSetupOf(draft: untouched),
      ),
    );

    expect(find.text('Já vêm do pedido.'), findsOneWidget);
    expect(find.text('Falta o horário de Theo e Alice.'), findsOneWidget);
    expect(primaryActionOf(tester, 'Continuar'), isNull);
  });

  testWidgets('the schedule tells a student left without days', (tester) async {
    final draft = filledDraftOf(newRequestForSiblings);
    await pumpState(
      tester,
      stateAt(
        ProposalComposerStep.schedule,
        setup: composerSetupOf(
          draft: draft.copyWith(
            items: [
              draft.items.first,
              ProposalDraftItem(
                dependentToken: draft.items.last.dependentToken,
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      find.text('Deixe pelo menos um trecho para cada aluno.'),
      findsOneWidget,
    );
    expect(primaryActionOf(tester, 'Continuar'), isNull);
  });

  group('conditions', () {
    testWidgets('each one opens its sheet and is saved', (tester) async {
      await pumpState(tester, stateAt(ProposalComposerStep.conditions));

      await tapText(tester, 'Vencimento');
      expect(find.text('Dia do mês em que a família paga.'), findsOneWidget);
      await tapText(tester, '15');
      await tapText(tester, 'Salvar');
      verify(() => cubit.changeDueDay(15)).called(1);

      await tapText(tester, 'Taxa de reserva');
      await tester.enterText(find.byType(TextField), '150');
      await tapText(tester, 'Salvar');
      verify(() => cubit.changeEnrollmentFee(any())).called(1);

      await tapText(tester, 'Reajuste');
      await tapText(tester, 'Voltar');
      verifyNever(() => cubit.changeAdjustmentPolicy(any()));
    });

    testWidgets('says where they came from', (tester) async {
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.conditions,
          setup: composerSetupOf(hasDefaultConditions: true),
        ),
      );

      expect(find.text('Iguais às da sua última proposta.'), findsOneWidget);
    });

    testWidgets('keeping them is offered only in a first proposal', (
      tester,
    ) async {
      await pumpState(tester, stateAt(ProposalComposerStep.conditions));
      await tapText(tester, 'Usar sempre estas condições');
      verify(() => cubit.changeKeepsConditions(false)).called(1);

      await tester.pumpWidget(const SizedBox());
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.conditions,
          setup: composerSetupOf(
            request: adjustmentRequest,
            previousVersion: TestProposal(
              serviceRequestToken: 'request-adjust',
            ),
          ),
        ),
      );
      expect(find.byType(KeepConditionsCard), findsNothing);
    });
  });

  group('review', () {
    testWidgets('each part goes back to its step', (tester) async {
      await pumpState(tester, stateAt(ProposalComposerStep.review));

      expect(find.text('Revisar proposta'), findsOneWidget);
      expect(find.text('Total de R\$${nbsp}4.080'), findsOneWidget);

      final edits = find.text('Alterar');
      expect(edits, findsNWidgets(3));
      for (var index = 0; index < 3; index++) {
        await tester.tap(edits.at(index));
      }
      verifyInOrder([
        () => cubit.openStep(ProposalComposerStep.price),
        () => cubit.openStep(ProposalComposerStep.schedule),
        () => cubit.openStep(ProposalComposerStep.conditions),
      ]);

      await tapText(tester, 'Enviar proposta');
      verify(() => cubit.send()).called(1);
    });

    testWidgets('shows the total that will be sent', (tester) async {
      final setup = composerSetupOf();
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.review,
          // 1.000 in 12 times is 83,33 a month, which adds up to 999,96.
          setup: setup.withDraft(setup.draft.withTotalAmount(100000)),
        ),
      );

      expect(find.text('Total de R\$${nbsp}1.000'), findsOneWidget);
    });

    testWidgets('a new version says what the price was', (tester) async {
      final setup = composerSetupOf(
        request: adjustmentRequest,
        previousVersion: TestProposal(serviceRequestToken: 'request-adjust'),
      );
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.review,
          setup: setup.withDraft(setup.draft.withTotalAmount(360000)),
        ),
      );

      expect(find.text('Era R\$${nbsp}340/mês'), findsOneWidget);
      expect(find.text('Enviar nova versão'), findsOneWidget);
    });

    testWidgets('a step to finish is told and leads there', (tester) async {
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.review,
          setup: composerSetupOf(draft: untouched),
        ),
      );

      expect(find.textContaining('falta completar'), findsOneWidget);
      expect(primaryActionOf(tester, 'Enviar proposta'), isNull);
      await tapText(tester, 'Completar');
      verify(() => cubit.openStep(ProposalComposerStep.price)).called(1);
    });

    testWidgets('a van blocked since the last version is told', (tester) async {
      await pumpState(
        tester,
        stateAt(
          ProposalComposerStep.review,
          setup: composerSetupOf(
            request: adjustmentRequest,
            previousVersion: TestProposal(
              serviceRequestToken: 'request-adjust',
              vehicle: const TestProposalVehicle(token: 'van-sprinter'),
            ),
            vans: const [masterVan, sprinterVan],
            compliance: TestCompliance(
              vehicles: [
                approvedVehicle(masterVan),
                vehicleWith(sprinterVan, [
                  TestRequirement(
                    type: DocumentType.vehicleInspection,
                    state: ComplianceState.expired,
                  ),
                ]),
              ],
            ),
          ),
        ),
      );

      expect(find.text('A van mudou'), findsOneWidget);
      expect(
        find.text(
          'Vistoria vencida na Sprinter. Esta versão vai com a Master.',
        ),
        findsOneWidget,
      );
    });
  });

  group('what keeps it from being sent', () {
    Future<void> pumpObstacle(WidgetTester tester, SendObstacle obstacle) =>
        pumpState(
          tester,
          stateAt(ProposalComposerStep.review)
              .copyWith(obstacle: () => obstacle),
        );

    testWidgets('no van', (tester) async {
      await pumpObstacle(tester, const MissingVan());

      expect(find.text('Sua proposta está salva'), findsOneWidget);
      expect(find.text('Enviar proposta'), findsNothing);
      await tapText(tester, 'Cadastrar van');
      expect(called, ['register van']);
      verify(() => cubit.refreshVans()).called(1);
    });

    testWidgets('no address', (tester) async {
      await pumpObstacle(tester, const MissingPersonalAddress());

      expect(find.text('Falta o seu endereço'), findsOneWidget);
      await tapText(tester, 'Cadastrar endereço');
      expect(called, ['address']);
      verify(() => cubit.refreshPersonalAddress()).called(1);
    });

    testWidgets('documents, each with its situation', (tester) async {
      await pumpObstacle(
        tester,
        const BlockedDocuments([
          BlockedDocument(
            type: DocumentType.criminalRecord,
            situation: DocumentSituation.rejected,
          ),
          BlockedDocument(
            type: DocumentType.vehicleInspection,
            situation: DocumentSituation.expired,
            van: sprinterVan,
          ),
        ]),
      );

      expect(find.text('Documentos pendentes'), findsOneWidget);
      expect(find.text('Recusada pela Vanep'), findsOneWidget);
      await tapText(tester, 'Certidão criminal');
      await tapText(tester, 'Vistoria semestral da Sprinter');
      await tapText(tester, 'Atualizar documentos');
      expect(called, [
        'personal documents',
        'documents of Sprinter',
        'documents',
      ]);
      verify(() => cubit.refreshCompliance()).called(3);
    });

    testWidgets('only expired documents say so', (tester) async {
      await pumpObstacle(
        tester,
        BlockedDocuments([
          BlockedDocument(
            type: DocumentType.driverLicense,
            situation: DocumentSituation.expired,
            expiredOn: DateTime(2026, 9, 28),
          ),
        ]),
      );

      expect(find.text('Documentos vencidos'), findsOneWidget);
      expect(find.text('Venceu em 28/09'), findsOneWidget);
    });
  });

  group('sending', () {
    testWidgets('without internet it stays saved and can be tried again', (
      tester,
    ) async {
      final state = stateAt(ProposalComposerStep.review)
          .copyWith(isSending: true);
      await pumpState(
        tester,
        state,
        stream: Stream.value(
          state.copyWith(
            isSending: false,
            failure: const NegotiationNetworkFailure(),
          ),
        ),
      );

      expect(find.text('Proposta não enviada'), findsOneWidget);
      expect(
        find.text('Ela está salva. Confira sua internet e tente de novo.'),
        findsOneWidget,
      );
      await tapText(tester, 'Tentar de novo');
      verify(() => cubit.send()).called(1);
    });

    testWidgets('a request that is over leaves the composer', (tester) async {
      final state = stateAt(ProposalComposerStep.review)
          .copyWith(isSending: true);
      await pumpState(
        tester,
        state,
        stream: Stream.value(
          state.copyWith(
            isSending: false,
            failure: const NegotiationConflictFailure(detail: 'Já encerrou.'),
          ),
        ),
      );

      expect(results, [ProposalComposerOutcome.outdated]);
      expect(find.text('Já encerrou.'), findsOneWidget);
    });

    testWidgets('once sent it shows what comes next and closes as sent', (
      tester,
    ) async {
      final Proposal sent = TestProposal(
        createdAt: driverNow,
        validUntil: DateTime(2026, 10, 9, 12),
      );
      await pumpState(
        tester,
        stateAt(ProposalComposerStep.review).copyWith(sentProposal: sent),
      );

      expect(find.text('Proposta enviada!'), findsOneWidget);
      expect(find.text('até 09/10'), findsOneWidget);
      expect(find.text('R\$${nbsp}340/mês · 12x'), findsOneWidget);
      await tapText(tester, 'Ver negociações');
      expect(called, ['negotiations']);

      await tapText(tester, 'Theo e Alice');
      expect(results, [ProposalComposerOutcome.sent]);
    });
  });

  testWidgets('the back button goes to the previous step first', (
    tester,
  ) async {
    await pumpState(
      tester,
      stateAt(ProposalComposerStep.price).copyWith(
        visitedSteps: const [
          ProposalComposerStep.price,
          ProposalComposerStep.schedule,
        ],
      ),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    verify(() => cubit.goBack()).called(1);
    expect(results, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await pumpState(tester, stateAt(ProposalComposerStep.price));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(results, [null]);
  });

  testWidgets('a failure to load offers to try again', (tester) async {
    await pumpState(
      tester,
      ProposalComposerState(
        today: today,
        status: ProposalComposerStatus.loadFailed,
      ),
    );

    expect(find.byType(VanepLoadFailedView), findsOneWidget);
    await tapText(tester, 'Tentar novamente');
    verify(() => cubit.load()).called(1);
  });
}
