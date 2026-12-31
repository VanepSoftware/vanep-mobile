import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/places/place_suggestion.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_contract_icon.dart';
import 'package:vanep_mobile/core/ui/vanep_steps_card.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/dependents/domain/failures/dependent_failure.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/dependent_draft.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_state.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_detail_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_personal_data_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_pickup_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_school_days_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_school_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_readiness_card.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_school_week_bar.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_van_card.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_negotiation_changes.dart';
import 'package:vanep_mobile/modules/schools/domain/entities/school.dart';

import '../../client_vans/fixtures/client_vans_fixture.dart';
import '../../client_vans/support/client_vans_harness.dart';
import '../../conversations/conversations_mocks.dart';
import '../dependents_fixtures.dart';
import '../dependents_mocks.dart';
import 'dependents_page_harness.dart';

const pedro = TestDependent(
  token: 'dep-pedro',
  name: 'Pedro Oliveira',
  birthDate: '2015-03-22',
  gender: Gender.male,
  school: TestDependentSchool(),
  address: TestDependentAddress(),
);

const ana = TestDependent(token: 'dep-Ana', name: 'Ana Souza');

const davi = TestDependent(token: 'dep-davi', name: 'Davi Oliveira');

final weekdaysWithFullTimeThursday = SchoolWeek.fromDays([
  for (final day in [
    Weekday.monday,
    Weekday.tuesday,
    Weekday.wednesday,
    Weekday.friday,
  ])
    SchoolDay(weekday: day, shift: SchoolShift.morning),
  const SchoolDay(weekday: Weekday.thursday, shift: SchoolShift.fullTime),
]);

void main() {
  late MockDependentsCubit dependents;
  late DependentEditorDoubles doubles;

  setUpAll(registerDependentWidgetFallbacks);

  setUp(() {
    dependents = MockDependentsCubit();
    doubles = DependentEditorDoubles()..register();
    doubles.schoolDaysReturn(weekdaysWithFullTimeThursday);
    when(() => dependents.refreshReadiness()).thenAnswer((_) async {});
  });

  tearDown(getIt.reset);

  void seed(DependentsState state) {
    whenListen(
      dependents,
      const Stream<DependentsState>.empty(),
      initialState: state,
    );
  }

  DependentsState readyWith(
    List<TestDependent> list, {
    Map<String, Set<ContractReadinessField>>? readiness,
  }) {
    return DependentsState(
      status: DependentsStatus.ready,
      dependents: list,
      readinessByToken: readiness,
    );
  }

  Future<void> openDetail(
    WidgetTester tester,
    String token, {
    ClientVanActions? vanActions,
  }) {
    return pumpAndOpen(
      tester,
      dependentsHarness(
        dependents,
        (context) =>
            openDependentDetail(context, token, vanActions: vanActions),
      ),
    );
  }

  group('structure', () {
    testWidgets('the header shows the name and the age', (tester) async {
      seed(readyWith([testHelenaDependent, pedro]));

      await openDetail(tester, 'dep-helena');

      expect(find.text('Helena'), findsOneWidget);
      expect(find.text('Dependente'), findsOneWidget);
      expect(find.text('Helena Souza'), findsOneWidget);
      expect(find.textContaining('dependente padrão'), findsNothing);
    });

    testWidgets('the readiness card shows only while something is missing', (
      tester,
    ) async {
      seed(
        readyWith(
          [pedro],
          readiness: {
            'dep-pedro': {
              ContractReadinessField.school,
              ContractReadinessField.schoolDays,
            },
          },
        ),
      );

      await openDetail(tester, 'dep-pedro');

      expect(find.byType(DependentReadinessCard), findsOneWidget);
      expect(find.text('2 de 4'), findsOneWidget);
      expect(
        tester
            .widgetList<Icon>(find.byIcon(Icons.check))
            .map((icon) => icon.color),
        everyElement(VanepPalette.light.card),
      );
      expect(find.text('Completar cadastro'), findsOneWidget);
      expect(
        [
          for (final row in tester.widgetList<VanepStepRow>(
            find.byType(VanepStepRow),
          ))
            (row.step.title, row.step.state),
        ],
        [
          ('Data de nascimento', VanepStepState.done),
          ('Escola', VanepStepState.current),
          ('Dias e turnos', VanepStepState.pending),
          ('Embarque', VanepStepState.done),
        ],
      );
    });

    testWidgets('a ready dependent has no readiness card', (tester) async {
      seed(readyWith([pedro], readiness: {'dep-pedro': {}}));

      await openDetail(tester, 'dep-pedro');

      expect(find.byType(DependentReadinessCard), findsNothing);
    });

    testWidgets('an unavailable readiness shows no card', (tester) async {
      seed(readyWith([davi]));

      await openDetail(tester, 'dep-davi');

      expect(find.byType(DependentReadinessCard), findsNothing);
    });

    testWidgets('a complete dependent has no missing marks', (tester) async {
      seed(readyWith([pedro]));

      await openDetail(tester, 'dep-pedro');

      expect(find.text('Não informado'), findsNothing);
      expect(find.byType(DependentSchoolWeekBar), findsOneWidget);
    });

    testWidgets(
      'tapping Van menu item opens ClientVanDetailPage when van is linked',
      (tester) async {
        registerVans(
          ClientVansState(
            status: ClientVansStatus.loaded,
            vans: [testClientVan],
          ),
        );

        seed(readyWith([ana]));
        await openDetail(
          tester,
          'dep-Ana',
          vanActions: RecordedVanActions().actions,
        );

        await tester.ensureVisible(find.text('Van'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Van'));
        await tester.pumpAndSettle();

        expect(find.text('Carlos Souza'), findsWidgets);
        expect(find.text('SDF4E21'), findsOneWidget);
      },
    );

    testWidgets('the school row shows only the name of the school', (
      tester,
    ) async {
      const pedroAtDelta = TestDependent(
        token: 'dep-pedro',
        name: 'Pedro Oliveira',
        school: TestDependentSchool(address: TestDependentAddress()),
      );
      seed(readyWith([pedroAtDelta]));

      await openDetail(tester, 'dep-pedro');

      expect(find.text('Colégio Delta'), findsOneWidget);
      expect(find.textContaining('Brasília/DF'), findsNothing);
    });

    testWidgets('the pickup row shows the address in short', (tester) async {
      seed(readyWith([pedro]));

      await openDetail(tester, 'dep-pedro');

      expect(find.text('QNL 5 Conjunto A, 12 · Taguatinga'), findsOneWidget);
    });

    testWidgets('every missing item reads as not informed', (tester) async {
      doubles.schoolDaysReturn(const SchoolWeek.empty());
      seed(readyWith([davi]));

      await openDetail(tester, 'dep-davi');

      expect(find.text('Não informado'), findsNWidgets(4));
      expect(find.byType(DependentSchoolWeekBar), findsNothing);
    });
  });

  group('days and shifts row', () {
    testWidgets('shows the week bar and reads out the number of days', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      seed(readyWith([pedro]));

      await openDetail(tester, 'dep-pedro');

      expect(find.byType(DependentSchoolWeekBar), findsOneWidget);
      expect(find.bySemanticsLabel('Dias e turnos, 5 dias'), findsOneWidget);
      expect(find.text('Seg a sex'), findsNothing);
      semantics.dispose();
    });

    testWidgets('shows a skeleton while the week loads', (tester) async {
      final pending = Completer<Result<DependentFailure, SchoolWeek>>();
      when(() => doubles.findSchoolDays(any()))
          .thenAnswer((_) => pending.future);
      seed(readyWith([pedro]));

      await tester.pumpWidget(
        dependentsHarness(
          dependents,
          (context) => openDependentDetail(context, 'dep-pedro'),
        ),
      );
      await tester.tap(find.text(openLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(DependentSchoolWeekBarSkeleton), findsOneWidget);
      pending.complete(const Ok(SchoolWeek.empty()));
      await tester.pumpAndSettle();
    });

    testWidgets('a failed load offers to try again', (tester) async {
      final results = <Result<DependentFailure, SchoolWeek>>[
        const Err(DependentNetworkFailure()),
        Ok(weekdaysWithFullTimeThursday),
      ];
      when(() => doubles.findSchoolDays(any()))
          .thenAnswer((_) async => results.removeAt(0));
      seed(readyWith([pedro]));

      await openDetail(tester, 'dep-pedro');
      expect(find.byType(DependentSchoolWeekBar), findsNothing);

      expect(find.text('Tentar novamente'), findsOneWidget);
      await tester.tap(find.text('Dias e turnos'));
      await tester.pumpAndSettle();

      expect(find.byType(DependentSchoolWeekBar), findsOneWidget);
      expect(find.byType(DependentSchoolDaysPage), findsNothing);
    });
  });

  testWidgets('tapping Van redirects directly to the linked van detail', (
    tester,
  ) async {
    registerVans(
      ClientVansState(status: ClientVansStatus.loaded, vans: [testClientVan]),
    );

    seed(readyWith([ana]));
    await openDetail(
      tester,
      'dep-Ana',
      vanActions: RecordedVanActions().actions,
    );

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Em vigor até 17/12/2026'), findsOneWidget);

    await tester.tap(find.text('Van'));
    await tester.pumpAndSettle();

    expect(find.byType(ClientVanDetailPage), findsOneWidget);
    expect(find.text('SDF4E21'), findsOneWidget);
  });

  testWidgets('the contract of the linked van opens from the dependent', (
    tester,
  ) async {
    registerVans(
      ClientVansState(status: ClientVansStatus.loaded, vans: [testClientVan]),
    );
    final recorded = RecordedVanActions();

    seed(readyWith([ana]));
    await openDetail(tester, 'dep-Ana', vanActions: recorded.actions);
    await tester.tap(find.text('Van'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Contrato'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Contrato'));
    await tester.pumpAndSettle();

    expect(recorded.calls, ['contract ${testClientVan.contract!.token}']);
  });

  testWidgets('the contract row opens the contract detail directly', (
    tester,
  ) async {
    registerVans(
      ClientVansState(status: ClientVansStatus.loaded, vans: [testClientVan]),
    );
    final recorded = RecordedVanActions();

    seed(readyWith([ana]));
    await openDetail(tester, 'dep-Ana', vanActions: recorded.actions);
    await tester.tap(find.text('Contrato'));
    await tester.pumpAndSettle();

    expect(recorded.calls, ['contract ${testClientVan.contract!.token}']);
    expect(find.byType(ClientVanDetailPage), findsNothing);
  });

  for (final hasOpenNegotiation in [false, true]) {
    testWidgets('a van with the contract closed no longer counts, '
        'new quote: $hasOpenNegotiation', (tester) async {
      registerVans(
        ClientVansState(
          status: ClientVansStatus.loaded,
          vans: [
            testVan(
              status: ContractStatus.ended,
              hasOpenNegotiation: hasOpenNegotiation,
            ),
          ],
        ),
      );

      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana');

      expect(find.text('Sem van'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNothing);
    });
  }

  for (final status in [
    ClientVansStatus.loading,
    ClientVansStatus.loadFailed,
  ]) {
    testWidgets('vans not known yet are not a dependent without van, '
        '${status.name}', (tester) async {
      registerVans(ClientVansState(status: status));

      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana');

      expect(find.text('Van'), findsOneWidget);
      expect(find.text('Sem van'), findsNothing);
      expect(find.text('Contrato'), findsNothing);
    });
  }

  testWidgets('tapping Van loads again the vans that failed', (tester) async {
    final vansCubit = registerVans(
      const ClientVansState(
        status: ClientVansStatus.loadFailed,
        failure: ClientVansFailure.network,
      ),
    );

    seed(readyWith([ana]));
    await openDetail(tester, 'dep-Ana');
    await tester.tap(find.text('Van'));
    await tester.pumpAndSettle();

    verify(vansCubit.loadVans).called(1);
    expect(find.text('Não foi possível carregar suas vans.'), findsOneWidget);
  });

  testWidgets('the van shows once the retry loads it', (tester) async {
    final states = StreamController<ClientVansState>();
    addTearDown(states.close);
    final vansCubit = registerVans(
      const ClientVansState(status: ClientVansStatus.loadFailed),
    );
    whenListen(
      vansCubit,
      states.stream,
      initialState: const ClientVansState(status: ClientVansStatus.loadFailed),
    );
    when(vansCubit.loadVans).thenAnswer(
      (_) async => states.add(
        ClientVansState(status: ClientVansStatus.loaded, vans: [testClientVan]),
      ),
    );

    seed(readyWith([ana]));
    await openDetail(tester, 'dep-Ana');
    await tester.tap(find.text('Van'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Contrato'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a contract awaiting signatures shows no end date', (
    tester,
  ) async {
    registerVans(
      ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [testVan(status: ContractStatus.awaitingSignatures)],
      ),
    );

    seed(readyWith([ana]));
    await openDetail(tester, 'dep-Ana');

    expect(find.text('Contrato'), findsOneWidget);
    expect(find.byType(VanepContractIcon), findsOneWidget);
    expect(find.textContaining('Em vigor'), findsNothing);
  });

  testWidgets('a dependent without van only says so', (tester) async {
    registerVans(
      ClientVansState(status: ClientVansStatus.loaded, vans: [testClientVan]),
    );
    final recorded = RecordedVanActions();

    seed(readyWith([pedro]));
    await openDetail(tester, 'dep-pedro', vanActions: recorded.actions);

    final vanCard = find.byType(DependentVanCard);
    Finder inVanCard(IconData icon) =>
        find.descendant(of: vanCard, matching: find.byIcon(icon));
    expect(inVanCard(Icons.airport_shuttle_outlined), findsOneWidget);
    expect(inVanCard(Icons.chevron_right), findsNothing);
    expect(find.text('Contrato'), findsNothing);

    await tester.tap(find.text('Sem van'));
    await tester.pumpAndSettle();

    expect(recorded.calls, isEmpty);
    expect(find.byType(DependentDetailView), findsOneWidget);
  });

  group('removal', () {
    Future<void> confirmRemoval(WidgetTester tester) async {
      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();
      expect(find.text('Remover Pedro?'), findsOneWidget);
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();
    }

    testWidgets('a confirmed removal goes back to the list', (tester) async {
      when(() => dependents.removeDependent(any()))
          .thenAnswer((_) async => null);
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');

      await confirmRemoval(tester);

      verify(() => dependents.removeDependent('dep-pedro')).called(1);
      expect(find.byType(DependentDetailView), findsNothing);
      expect(find.text('Pedro foi removido da lista.'), findsOneWidget);
    });

    testWidgets('the detail keeps its content while closing', (tester) async {
      final states = StreamController<DependentsState>();
      addTearDown(states.close);
      whenListen(dependents, states.stream, initialState: readyWith([pedro]));
      when(() => dependents.removeDependent(any())).thenAnswer((_) async {
        states.add(readyWith([]));
        await Future<void>.delayed(Duration.zero);
        return null;
      });
      await openDetail(tester, 'dep-pedro');

      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Pedro Oliveira'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(DependentDetailView), findsNothing);
    });

    testWidgets('a failed removal stays with the message of the back', (
      tester,
    ) async {
      when(() => dependents.removeDependent(any())).thenAnswer(
        (_) async => const DependentRejectedFailure(
          detail: 'O dependente está num pedido de orçamento aberto.',
        ),
      );
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');

      await confirmRemoval(tester);

      expect(find.byType(DependentDetailView), findsOneWidget);
      expect(
        find.text('O dependente está num pedido de orçamento aberto.'),
        findsOneWidget,
      );
    });

    testWidgets('cancelling changes nothing', (tester) async {
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');
      expect(find.byIcon(Icons.person_remove_outlined), findsOneWidget);

      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(() => dependents.removeDependent(any()));
      expect(find.byType(DependentDetailView), findsOneWidget);
    });
  });

  group('removal under contract', () {
    testWidgets('the notice leads to the contract', (tester) async {
      registerContractWith(ana);
      final recorded = RecordedVanActions();
      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana', vanActions: recorded.actions);

      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();
      expect(
        find.text('Para remover Ana, primeiro cancele o contrato.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ir para o contrato'));
      await tester.pumpAndSettle();

      expect(recorded.calls, ['contract contract-of-link-1']);
      verifyNever(() => dependents.removeDependent(any()));
    });

    testWidgets('dismissing the notice changes nothing', (tester) async {
      registerContractWith(ana);
      final recorded = RecordedVanActions();
      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana', vanActions: recorded.actions);

      await tester.tap(find.text('Remover dependente'));
      await expectContractNotice(
        tester,
        'Para remover Ana, primeiro cancele o contrato.',
      );

      expect(recorded.calls, isEmpty);
      expect(find.byType(DependentDetailView), findsOneWidget);
      verifyNever(() => dependents.removeDependent(any()));
    });

    // The contract is closed on the server; the next read of the vans says so.
    void registerContractClosedOnNextRead() {
      final vansCubit = registerContractWith(ana);
      final states = StreamController<ClientVansState>();
      addTearDown(states.close);
      whenListen(vansCubit, states.stream, initialState: vansCubit.state);
      when(vansCubit.loadVans).thenAnswer(
        (_) async =>
            states.add(const ClientVansState(status: ClientVansStatus.loaded)),
      );
    }

    Future<void> visitContractAndComeBack(WidgetTester tester) async {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Text('contrato')),
        ),
      );
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();
    }

    testWidgets('a contract refused meanwhile no longer blocks the removal', (
      tester,
    ) async {
      registerContractClosedOnNextRead();
      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana');

      await tester.tap(find.text('Remover dependente'));
      await expectContractNotice(
        tester,
        'Para remover Ana, primeiro cancele o contrato.',
      );
      await visitContractAndComeBack(tester);
      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();

      expect(find.text('Remover Ana?'), findsOneWidget);
    });

    for (final row in ['Escola', 'Dias e turnos', 'Embarque']) {
      testWidgets('a contract refused meanwhile unlocks $row', (tester) async {
        registerContractClosedOnNextRead();
        seed(readyWith([ana]));
        await openDetail(tester, 'dep-Ana');

        await visitContractAndComeBack(tester);
        await tester.tap(find.text(row));
        await tester.pumpAndSettle();

        expect(find.text('Salvar'), findsOneWidget);
        expect(find.byIcon(Icons.lock_outline), findsNothing);
      });
    }

    testWidgets('a contract closed by the driver unblocks the open screen', (
      tester,
    ) async {
      final changes = StreamController<void>.broadcast();
      addTearDown(changes.close);
      getIt.unregister<WatchNegotiationChanges>();
      registerNegotiationChanges(getIt, changes.stream);
      registerContractClosedOnNextRead();
      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana');

      changes.add(null);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();

      expect(find.text('Remover Ana?'), findsOneWidget);
    });

    testWidgets('without the vans it asks for confirmation as usual', (
      tester,
    ) async {
      registerVans(const ClientVansState(status: ClientVansStatus.loadFailed));
      seed(readyWith([ana]));
      await openDetail(tester, 'dep-Ana');

      await tester.tap(find.text('Remover dependente'));
      await tester.pumpAndSettle();

      expect(find.text('Remover Ana?'), findsOneWidget);
    });
  });

  group('incomplete profile under contract', () {
    Future<void> completeProfileWith(
      WidgetTester tester,
      Set<ContractReadinessField> gaps,
    ) async {
      registerContractWith(ana);
      seed(readyWith([ana], readiness: {'dep-Ana': gaps}));
      await openDetail(tester, 'dep-Ana');
      await tester.tap(find.text('Completar cadastro'));
      await tester.pumpAndSettle();
    }

    testWidgets('what the contract locks opens the notice', (tester) async {
      await completeProfileWith(tester, {
        ContractReadinessField.school,
        ContractReadinessField.schoolDays,
      });

      await expectContractNotice(
        tester,
        'Para completar o cadastro, solicite uma alteração no contrato.',
      );
      expect(find.byType(DependentDetailView), findsOneWidget);
    });

    testWidgets('the birth date can still be filled, without the other steps', (
      tester,
    ) async {
      await completeProfileWith(tester, {
        ContractReadinessField.birthDate,
        ContractReadinessField.school,
      });

      expect(find.text('Contrato em andamento'), findsNothing);
      expect(find.text('Passo 1 de 1'), findsOneWidget);
    });
  });

  group('editors', () {
    testWidgets('the school row saves the new school into the list', (
      tester,
    ) async {
      const pedroAtHorizonte = TestDependent(
        token: 'dep-pedro',
        name: 'Pedro Oliveira',
        school: TestDependentSchool(
          token: 'school-horizonte',
          name: 'Colégio Horizonte',
        ),
      );
      doubles
        ..searchAnswers(
          const Ok([
            PlaceSuggestion(
              placeId: 'place-horizonte',
              primaryText: 'Colégio Horizonte',
              secondaryText: 'Taguatinga',
            ),
          ]),
        )
        ..updateReturns(pedroAtHorizonte);
      when(
        () => doubles.resolveSchool(
          placeId: any(named: 'placeId'),
          sessionToken: any(named: 'sessionToken'),
        ),
      ).thenAnswer(
        (_) async => const Ok(
          School(token: 'school-horizonte', name: 'Colégio Horizonte'),
        ),
      );
      when(() => doubles.session.completeAfterHandover()).thenReturn(null);
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');

      await tester.tap(find.text('Escola'));
      await tester.pumpAndSettle();
      expect(find.byType(DependentSchoolPage), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Colégio');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Colégio Horizonte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(DependentSchoolPage), findsNothing);
      verify(() => dependents.replaceDependent(pedroAtHorizonte)).called(1);
      verify(() => dependents.refreshReadiness()).called(1);
    });

    testWidgets('the days row puts the saved week on the bar', (tester) async {
      doubles.schoolDaysReturn(const SchoolWeek.empty());
      final saved = const SchoolWeek.empty().turnOn(Weekday.monday);
      when(
        () => doubles.replaceSchoolDays(
          dependentToken: any(named: 'dependentToken'),
          week: any(named: 'week'),
        ),
      ).thenAnswer((_) async => Ok(saved));
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');
      expect(find.byType(DependentSchoolWeekBar), findsNothing);

      await tester.tap(find.text('Dias e turnos'));
      await tester.pumpAndSettle();
      expect(find.byType(DependentSchoolDaysPage), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Segunda: tem aula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(DependentSchoolDaysPage), findsNothing);
      expect(find.byType(DependentSchoolWeekBar), findsOneWidget);
      verify(() => dependents.refreshReadiness()).called(1);
    });

    testWidgets('the pickup row saves the new address into the list', (
      tester,
    ) async {
      doubles.updateReturns(pedro);
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');

      await tester.tap(find.text('Embarque'));
      await tester.pumpAndSettle();
      expect(find.byType(DependentPickupPage), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, '12'), '340');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(DependentPickupPage), findsNothing);
      final draft =
          verify(
                () => doubles.updateDependent(
                  snapshot: pedro,
                  draft: captureAny(named: 'draft'),
                ),
              ).captured.single
              as DependentDraft;
      expect(draft.address.number, '340');
      verify(() => dependents.replaceDependent(pedro)).called(1);
    });

    testWidgets('the personal data row saves the new name into the list', (
      tester,
    ) async {
      doubles.updateReturns(pedro);
      seed(readyWith([pedro]));
      await openDetail(tester, 'dep-pedro');

      await tester.tap(find.text('Dados pessoais'));
      await tester.pumpAndSettle();
      expect(find.byType(DependentPersonalDataPage), findsOneWidget);
      await tester.enterText(fieldLabeled('Nome'), 'Pedro O. Lima');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(DependentPersonalDataPage), findsNothing);
      verify(() => dependents.replaceDependent(pedro)).called(1);
      verify(() => dependents.refreshReadiness()).called(1);
    });
  });
}
