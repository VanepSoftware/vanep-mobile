import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_week_legs_grid.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/submission_status.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/proposal_composer_page.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';

import '../../../core/ui/localized_harness.dart';
import '../../driver_documents/driver_documents_fixture.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../../driver_van_central/driver_van_central_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const nbsp = ' ';

final today = DateTime(2026, 10, 2);

final requestWithWednesdayOutbound = TestDriverServiceRequest(
  token: 'request-new',
  items: [TestDriverRequestItem(days: wednesdayOutboundOnly)],
);

ProposalComposerState readyState({
  List<DriverVan> vans = const [masterVan],
  int? totalAmountCents,
  int? installments,
  DriverCompliance? compliance,
  PersonalAddressStatus personalAddress = PersonalAddressStatus.present,
  Proposal? previousVersion,
  DriverServiceRequest? request,
  Map<String, DriverOccupancy> occupancies = const {},
  String? vehicleToken,
}) {
  final setup = ProposalComposerSetup.from(
    request: request ?? requestWithWednesdayOutbound,
    vans: vans,
    compliance: compliance,
    personalAddress: personalAddress,
    previousVersion: previousVersion,
    occupancies: occupancies,
  );
  return ProposalComposerState(
    today: today,
    status: ProposalComposerStatus.ready,
    setup: setup.withDraft(
      setup.draft
          .withTotalAmount(totalAmountCents)
          .withInstallments(installments)
          .withVehicle(vehicleToken ?? setup.draft.vehicleToken),
    ),
  );
}

void main() {
  late MockProposalComposerCubit cubit;
  late int registeredVans;
  late List<String> calls;

  setUp(() {
    cubit = MockProposalComposerCubit();
    registeredVans = 0;
    calls = [];
    when(() => cubit.load()).thenAnswer((_) async {});
    when(() => cubit.refreshVans()).thenAnswer((_) async {});
    when(() => cubit.refreshCompliance()).thenAnswer((_) async {});
    when(() => cubit.refreshPersonalAddress()).thenAnswer((_) async {});
  });

  Future<void> pumpComposer(
    WidgetTester tester,
    ProposalComposerState state, {
    Stream<ProposalComposerState>? changes,
  }) async {
    tester.view.physicalSize = const Size(360, 4200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      changes ?? const Stream<ProposalComposerState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<ProposalComposerCubit>.value(
          value: cubit,
          child: ProposalComposerPage(
            actions: ProposalComposerActions(
              onRegisterVan: () async => registeredVans++,
              onOpenPersonalAddress: () async => calls.add('address'),
              onOpenPersonalDocuments: () async => calls.add('personal docs'),
              onOpenVanDocuments: (van) async =>
                  calls.add('van docs ${van.token}'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('titles the proposal with the parent and the children', (
    tester,
  ) async {
    await pumpComposer(tester, readyState());

    expect(find.text('Nova proposta'), findsOneWidget);
    expect(find.text('Maria · Theo'), findsOneWidget);
  });

  testWidgets('too many installments asks for the range in short', (
    tester,
  ) async {
    await pumpComposer(tester, readyState(installments: 13));

    expect(find.text('De 1 a 12'), findsOneWidget);
  });

  testWidgets('a total below one cent per installment says so', (tester) async {
    await pumpComposer(
      tester,
      readyState(totalAmountCents: 11, installments: 12),
    );

    expect(find.text('Pelo menos 1 centavo por parcela'), findsOneWidget);
  });

  testWidgets('asks the amounts, the installments and the due day', (
    tester,
  ) async {
    await pumpComposer(tester, readyState());

    expect(find.textContaining('Mensalidade'), findsNothing);
    expect(find.text('Total do contrato'), findsOneWidget);
    expect(find.text('Parcelas'), findsOneWidget);
    expect(find.text('Dia de vencimento'), findsOneWidget);
    expect(find.text('Início'), findsOneWidget);
    expect(find.text('Fim'), findsOneWidget);
  });

  testWidgets('a leg the family did not ask for cannot be turned on', (
    tester,
  ) async {
    await pumpComposer(tester, readyState());

    final wednesdayReturn = tester.widget<WeekLegCellButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is WeekLegCellButton && widget.label == 'Quarta, Volta',
      ),
    );

    expect(find.text('Conforme o pedido'), findsOneWidget);
    expect(wednesdayReturn.cell.isEnabled, isFalse);
  });

  testWidgets('toggling a requested leg reaches the cubit', (tester) async {
    when(() => cubit.toggleLeg('dep-theo', RouteLeg.homebound, Weekday.monday))
        .thenReturn(null);
    await pumpComposer(tester, readyState());

    await tester.tap(find.bySemanticsLabel('Segunda, Volta'));

    verify(
      () => cubit.toggleLeg('dep-theo', RouteLeg.homebound, Weekday.monday),
    ).called(1);
  });

  testWidgets('each requested leg asks one time per day', (tester) async {
    await pumpComposer(tester, readyState());

    expect(find.text('Embarque em casa'), findsNothing);
    expect(find.text('Saída da escola'), findsNothing);
    expect(find.bySemanticsLabel('Horário da Ida, Quarta'), findsOneWidget);
    expect(find.bySemanticsLabel('Horário da Volta, Segunda'), findsOneWidget);
    expect(find.bySemanticsLabel('Horário da Volta, Quarta'), findsNothing);
    expect(find.text('—'), findsOneWidget);
    expect(find.textContaining('até'), findsNothing);
  });

  testWidgets('applying to every day copies the first time of each leg', (
    tester,
  ) async {
    const pickup = ClockTime(hour: 12, minute: 5);
    const leaveSchool = ClockTime(hour: 18, minute: 0);
    final state = readyState();
    final setup = state.setup!;
    when(() => cubit.applyTimeToEveryDay('dep-theo', RouteLeg.outbound, pickup))
        .thenReturn(null);
    when(
      () => cubit.applyTimeToEveryDay(
        'dep-theo',
        RouteLeg.homebound,
        leaveSchool,
      ),
    ).thenReturn(null);
    await pumpComposer(
      tester,
      state.copyWith(
        setup: setup.withDraft(
          setup.draft
              .withTime('dep-theo', Weekday.monday, RouteLeg.outbound, pickup)
              .withTime(
                'dep-theo',
                Weekday.monday,
                RouteLeg.homebound,
                leaveSchool,
              ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Aplicar a todos os dias'));
    await tester.tap(find.text('Aplicar a todos os dias'));

    verify(
      () => cubit.applyTimeToEveryDay('dep-theo', RouteLeg.outbound, pickup),
    ).called(1);
    verify(
      () => cubit.applyTimeToEveryDay(
        'dep-theo',
        RouteLeg.homebound,
        leaveSchool,
      ),
    ).called(1);
  });

  testWidgets('a picked time reaches the cubit', (tester) async {
    when(
      () => cubit.changeTime(
        'dep-theo',
        Weekday.monday,
        RouteLeg.outbound,
        const ClockTime(hour: 7, minute: 0),
      ),
    ).thenReturn(null);
    await pumpComposer(tester, readyState());

    await tester.tap(find.bySemanticsLabel('Horário da Ida, Segunda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    verify(
      () => cubit.changeTime(
        'dep-theo',
        Weekday.monday,
        RouteLeg.outbound,
        const ClockTime(hour: 7, minute: 0),
      ),
    ).called(1);
  });

  testWidgets('the conditions offer both options of each menu', (tester) async {
    await pumpComposer(tester, readyState());

    expect(find.text('Taxa de reserva'), findsOneWidget);
    expect(find.text('Sem reajuste'), findsOneWidget);
    expect(find.text('IPCA na renovação'), findsOneWidget);
    expect(find.text('Aviso de 30 dias'), findsOneWidget);
    expect(find.text('Aviso de 30 dias + 10% do saldo'), findsOneWidget);
    expect(find.text('Mensagem'), findsOneWidget);
  });

  testWidgets('the validity is its own section, after the conditions', (
    tester,
  ) async {
    await pumpComposer(tester, readyState());

    expect(find.text('Validade da proposta'), findsOneWidget);
    expect(find.text('Dias para a família responder'), findsOneWidget);
    expect(
      find.text(
        'Prazo para a família aceitar. Depois dele, a proposta vence. '
        'Até 7 dias.',
      ),
      findsOneWidget,
    );
    expect(find.text('Validade em dias'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Validade da proposta')).dy,
      greaterThan(
        tester.getTopLeft(find.text('Aviso de 30 dias + 10% do saldo')).dy,
      ),
    );
  });

  Future<void> openVans(WidgetTester tester) async {
    await tester.tap(find.byType(ComposerVanSelect));
    await tester.pumpAndSettle();
  }

  testWidgets('the van comes before the values', (tester) async {
    await pumpComposer(tester, readyState());

    expect(
      tester.getTopLeft(find.text('Van')).dy,
      lessThan(tester.getTopLeft(find.text('Valores')).dy),
    );
  });

  testWidgets('one van is shown without asking', (tester) async {
    await pumpComposer(tester, readyState());

    expect(find.text('Master · JKL1A23'), findsOneWidget);
    expect(find.text('15 lugares'), findsOneWidget);
    expect(find.text('Escolha a van'), findsNothing);
    expect(find.byType(ComposerVanOption), findsNothing);

    await openVans(tester);

    expect(
      find.descendant(
        of: find.byType(ComposerVanOption),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
  });

  testWidgets('one van shows the vacancies of each requested shift', (
    tester,
  ) async {
    await pumpComposer(
      tester,
      readyState(
        request: TestDriverServiceRequest(items: afternoonSiblings),
        occupancies: {'van-master': afternoonOccupancy},
      ),
    );

    expect(find.text('15 lugares  ·  Tarde: 3 vagas'), findsOneWidget);
  });

  testWidgets('with several vans the vacancies follow the chosen van', (
    tester,
  ) async {
    await pumpComposer(
      tester,
      readyState(
        vans: const [masterVan, sprinterVan],
        vehicleToken: 'van-sprinter',
        request: TestDriverServiceRequest(items: afternoonSiblings),
        occupancies: {
          'van-master': afternoonOccupancy,
          'van-sprinter': const TestDriverOccupancy(
            shifts: [TestShiftOccupancy(OperationShift.afternoon, 5)],
            students: 5,
            studentsWithFamily: 0,
          ),
        },
      ),
    );

    expect(find.textContaining('Tarde: 13 vagas'), findsOneWidget);
    expect(find.textContaining('Tarde: 3 vagas'), findsNothing);
  });

  testWidgets('a full shift says lotada in the composer', (tester) async {
    await pumpComposer(
      tester,
      readyState(
        request: TestDriverServiceRequest(items: afternoonSiblings),
        occupancies: {
          'van-master': const TestDriverOccupancy(
            shifts: [TestShiftOccupancy(OperationShift.afternoon, 15)],
            students: 15,
            studentsWithFamily: 0,
          ),
        },
      ),
    );

    expect(find.text('15 lugares  ·  Tarde: lotada'), findsOneWidget);
  });

  testWidgets('without the occupancy no vacancies show', (tester) async {
    await pumpComposer(
      tester,
      readyState(request: TestDriverServiceRequest(items: afternoonSiblings)),
    );

    expect(find.textContaining('vagas'), findsNothing);
  });

  testWidgets('two vans ask to choose one', (tester) async {
    when(() => cubit.chooseVehicle('van-sprinter')).thenReturn(null);
    await pumpComposer(
      tester,
      readyState(vans: const [masterVan, sprinterVan]),
    );

    expect(find.text('Escolha a van'), findsOneWidget);

    await openVans(tester);
    await tester.tap(find.text('Sprinter · ABC1D23'));
    await tester.pumpAndSettle();

    verify(() => cubit.chooseVehicle('van-sprinter')).called(1);
    expect(find.byType(ComposerVanOption), findsNothing);
  });

  testWidgets('without a van it leads to the van registration', (tester) async {
    await pumpComposer(tester, readyState(vans: const []));

    await tester.tap(find.text('Cadastrar Van'));
    await tester.pumpAndSettle();

    expect(registeredVans, 1);
    verify(() => cubit.refreshVans()).called(1);
    verify(() => cubit.refreshCompliance()).called(1);
  });

  testWidgets('the footer previews the installment and has no commission', (
    tester,
  ) async {
    await pumpComposer(
      tester,
      readyState(totalAmountCents: 744000, installments: 12),
    );

    expect(
      find.text('R\$${nbsp}620/mês · 12x', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text(
        'Proposta válida por 7 dias. Em caso de aceite, o contrato é gerado.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('comissão'), findsNothing);
    expect(find.textContaining('você recebe'), findsNothing);
  });

  testWidgets('an incomplete proposal cannot be sent', (tester) async {
    await pumpComposer(tester, readyState());

    await tester.tap(find.text('Enviar proposta'));

    verifyNever(() => cubit.send());
  });

  testWidgets('a period too long shows its error', (tester) async {
    final state = readyState();
    await pumpComposer(
      tester,
      ProposalComposerState(
        today: today,
        status: ProposalComposerStatus.ready,
        setup: state.setup!.withDraft(
          state.draft!.withEndsOn(DateTime(2028, 3, 1)),
        ),
      ),
    );

    expect(find.text('O período pode ter até 12 meses.'), findsOneWidget);
  });

  testWidgets('a 422 shows the message and keeps the screen', (tester) async {
    final ready = readyState();
    await pumpComposer(
      tester,
      ready,
      changes: Stream.value(
        ready.copyWith(
          failure: const NegotiationRejectedFailure(
            detail: 'Horário inválido.',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Horário inválido.'), findsOneWidget);
    expect(find.text('Nova proposta'), findsOneWidget);
  });

  testWidgets('a student without a leg is the only one who shows that error', (
    tester,
  ) async {
    final setup = ProposalComposerSetup.from(
      request: newRequestForSiblings,
      vans: const [masterVan],
    );
    final withLeg = setup.draft.items.first;
    final withoutLeg = setup.draft.items.last.copyWith(timesBySlot: const {});
    await pumpComposer(
      tester,
      ProposalComposerState(
        today: today,
        status: ProposalComposerStatus.ready,
        setup: setup.withDraft(
          setup.draft.copyWith(items: [withLeg, withoutLeg]),
        ),
      ),
    );

    expect(find.text('Dias e trechos'), findsNothing);
    expect(find.text('Horários'), findsNothing);
    expect(find.text('Theo'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
    expect(
      find.text('Deixe pelo menos um trecho para cada aluno.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<DetailSection>(
            find.ancestor(
              of: find.text('Deixe pelo menos um trecho para cada aluno.'),
              matching: find.byType(DetailSection),
            ),
          )
          .title,
      'Alice',
    );
  });

  group('the credentials and the address', () {
    TestCompliance vanWith(String token, TestRequirement requirement) =>
        TestCompliance(
          vehicles: [
            for (final van in const [masterVan, sprinterVan])
              TestVehicle(
                token: van.token,
                plate: van.plate,
                model: van.model,
                requirements: van.token == token ? [requirement] : const [],
              ),
          ],
        );

    final expiredSprinter = vanWith(
      'van-sprinter',
      TestRequirement(
        type: DocumentType.vehicleInspection,
        state: ComplianceState.expired,
      ),
    );

    testWidgets('a blocked van is disabled with the reason and a fix', (
      tester,
    ) async {
      when(() => cubit.chooseVehicle(any())).thenReturn(null);
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan, sprinterVan],
          compliance: expiredSprinter,
        ),
      );

      expect(find.byType(ComposerBlockedCard), findsNothing);
      await openVans(tester);
      expect(find.text('Vistoria vencida'), findsOneWidget);
      expect(find.text('Resolver'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ComposerVanOption),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Sprinter · ABC1D23'));
      await tester.pumpAndSettle();

      verifyNever(() => cubit.chooseVehicle('van-sprinter'));
      expect(calls, ['van docs van-sprinter']);
      verify(() => cubit.refreshCompliance()).called(1);
    });

    testWidgets('a blocked van lists every document of its own', (
      tester,
    ) async {
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan, sprinterVan],
          compliance: TestCompliance(
            vehicles: [
              TestVehicle(
                token: 'van-master',
                plate: 'JKL1A23',
                model: 'Master',
                requirements: const [],
              ),
              TestVehicle(
                token: 'van-sprinter',
                plate: 'ABC1D23',
                model: 'Sprinter',
                requirements: [
                  TestRequirement(
                    type: DocumentType.vehicleInspection,
                    state: ComplianceState.expired,
                  ),
                  TestRequirement(
                    type: DocumentType.vehicleRegistration,
                    state: ComplianceState.rejected,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      await openVans(tester);
      expect(find.text('Vistoria vencida'), findsOneWidget);
      expect(find.text('CRLV recusado'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ComposerVanOption),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsOneWidget,
      );
    });

    testWidgets('with no van to offer, its documents count in the card', (
      tester,
    ) async {
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan],
          compliance: TestCompliance(
            driverRequirements: [
              TestRequirement(
                type: DocumentType.criminalRecord,
                state: ComplianceState.expired,
              ),
            ],
            vehicles: [
              TestVehicle(
                token: 'van-master',
                plate: 'JKL1A23',
                model: 'Master',
                requirements: [
                  TestRequirement(
                    type: DocumentType.vehicleRegistration,
                    state: ComplianceState.expired,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      expect(find.text('2 documentos vencidos'), findsOneWidget);
      expect(
        find.text('Envio de propostas bloqueado até a regularização'),
        findsOneWidget,
      );

      await tester.tap(find.text('2 documentos vencidos'));
      await tester.pumpAndSettle();

      expect(calls, ['personal docs']);
      verify(() => cubit.refreshCompliance()).called(1);
    });

    testWidgets('only van documents lead to that van', (tester) async {
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan],
          compliance: TestCompliance(
            vehicles: [
              TestVehicle(
                token: 'van-master',
                plate: 'JKL1A23',
                model: 'Master',
                requirements: [
                  TestRequirement(
                    type: DocumentType.vehicleRegistration,
                    state: ComplianceState.expired,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('1 documento vencido'));
      await tester.pumpAndSettle();

      expect(calls, ['van docs van-master']);
    });

    testWidgets('the driver documents are counted once, above the vans', (
      tester,
    ) async {
      when(() => cubit.chooseVehicle(any())).thenReturn(null);
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan, sprinterVan],
          compliance: TestCompliance(
            driverRequirements: [
              TestRequirement(
                type: DocumentType.driverLicense,
                state: ComplianceState.expired,
              ),
              TestRequirement(
                type: DocumentType.criminalRecord,
                state: ComplianceState.rejected,
              ),
            ],
            vehicles: [
              TestVehicle(
                token: 'van-master',
                plate: 'JKL1A23',
                model: 'Master',
                requirements: const [],
              ),
              TestVehicle(
                token: 'van-sprinter',
                plate: 'ABC1D23',
                model: 'Sprinter',
                requirements: const [],
              ),
            ],
          ),
        ),
      );

      expect(find.text('2 documentos com pendência'), findsOneWidget);
      await openVans(tester);
      expect(find.text('CNH vencida'), findsNothing);

      await tester.tap(find.text('Sprinter · ABC1D23'));
      await tester.pumpAndSettle();
      verify(() => cubit.chooseVehicle('van-sprinter')).called(1);

      await tester.tap(find.text('2 documentos com pendência'));
      await tester.pumpAndSettle();

      expect(calls, ['personal docs']);
      verify(() => cubit.refreshCompliance()).called(1);
    });

    testWidgets('a van swapped from the previous version is announced', (
      tester,
    ) async {
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan, sprinterVan],
          compliance: expiredSprinter,
          previousVersion: TestProposal(
            serviceRequestToken: 'request-new',
            vehicle: const TestProposalVehicle(token: 'van-sprinter'),
          ),
        ),
      );

      expect(
        find.text(
          'A Sprinter 2021 · 18 lugares · ABC1D23 ficou indisponível '
          '(vistoria vencida). A proposta vai com a Master 2019 · 15 '
          'lugares · JKL1A23.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a new proposal with the van chosen has no swap notice', (
      tester,
    ) async {
      await pumpComposer(
        tester,
        readyState(
          vans: const [masterVan, sprinterVan],
          compliance: expiredSprinter,
        ),
      );

      expect(find.textContaining('ficou indisponível'), findsNothing);
    });

    testWidgets('a single blocked van also shows the reason', (tester) async {
      await pumpComposer(
        tester,
        readyState(vans: const [sprinterVan], compliance: expiredSprinter),
      );

      expect(find.text('Escolha a van'), findsOneWidget);
      await openVans(tester);
      expect(find.text('Vistoria vencida'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ComposerVanOption),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a document in review is announced and the send stays', (
      tester,
    ) async {
      await pumpComposer(
        tester,
        readyState(
          compliance: vanWith(
            'van-master',
            TestRequirement(
              type: DocumentType.vehicleInspection,
              state: ComplianceState.pending,
              current: TestSubmission(status: SubmissionStatus.pending),
            ),
          ),
          totalAmountCents: 744000,
          installments: 12,
        ),
      );

      expect(find.text('Vistoria em análise'), findsOneWidget);
      expect(
        find.text('Você pode enviar. O aceite depende da aprovação da Vanep.'),
        findsOneWidget,
      );
      expect(find.text('Vistoria vencida'), findsNothing);
    });

    testWidgets('two documents in review get one title', (tester) async {
      await pumpComposer(
        tester,
        readyState(
          compliance: TestCompliance(
            driverRequirements: [
              TestRequirement(
                type: DocumentType.criminalRecord,
                state: ComplianceState.pending,
                current: TestSubmission(status: SubmissionStatus.pending),
              ),
              TestRequirement(
                type: DocumentType.driverLicense,
                state: ComplianceState.pending,
                current: TestSubmission(status: SubmissionStatus.pending),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Documentos em análise'), findsOneWidget);
    });

    testWidgets('without an address it asks for one and cannot send', (
      tester,
    ) async {
      await pumpComposer(
        tester,
        readyState(personalAddress: PersonalAddressStatus.missing),
      );

      expect(find.text('Cadastre seu endereço'), findsOneWidget);
      expect(find.text('Necessário para enviar a proposta.'), findsOneWidget);
      await tester.tap(find.text('Cadastre seu endereço'));
      await tester.pumpAndSettle();

      expect(calls, ['address']);
      verify(() => cubit.refreshPersonalAddress()).called(1);
    });

    testWidgets('with an address there is no address banner', (tester) async {
      await pumpComposer(tester, readyState());

      expect(find.text('Cadastre seu endereço'), findsNothing);
    });

    testWidgets('the reservation fee says it holds the seat', (tester) async {
      await pumpComposer(tester, readyState());

      expect(find.text('Taxa de reserva'), findsOneWidget);
      expect(find.text('Garante a vaga.'), findsOneWidget);
      expect(find.textContaining('abatida'), findsNothing);
    });

    Future<void> pumpBlocked(
      WidgetTester tester,
      List<BlockedCredential> blocked,
    ) async {
      final ready = readyState();
      await pumpComposer(
        tester,
        ready,
        changes: Stream.value(ready.copyWith(blockedCredentials: blocked)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('credentials refused by the back are listed in a sheet', (
      tester,
    ) async {
      await pumpBlocked(tester, const [
        BlockedCredential(
          type: DocumentType.criminalRecord,
          situation: DocumentSituation.rejected,
        ),
        BlockedCredential(
          type: DocumentType.vehicleInspection,
          situation: DocumentSituation.expired,
          van: sprinterVan,
        ),
        BlockedCredential(type: DocumentType.vehicleRegistration),
      ]);

      expect(find.text('Proposta não enviada'), findsOneWidget);
      expect(
        find.text(
          'Estes documentos dependem de você. Envie a versão nova para poder '
          'mandar a proposta:',
        ),
        findsOneWidget,
      );
      expect(find.text('Certidão criminal recusada'), findsOneWidget);
      expect(find.text('Documento pessoal'), findsOneWidget);
      expect(find.text('Vistoria vencida'), findsOneWidget);
      expect(find.text('Sprinter · ABC1D23'), findsOneWidget);
      expect(find.text('CRLV'), findsOneWidget);
    });

    testWidgets('see documents opens the personal ones when one is refused', (
      tester,
    ) async {
      await pumpBlocked(tester, const [
        BlockedCredential(type: DocumentType.criminalRecord),
      ]);

      await tester.tap(find.text('Ver documentos'));
      await tester.pumpAndSettle();

      expect(calls, ['personal docs']);
      verify(() => cubit.refreshCompliance()).called(1);
    });

    testWidgets('see documents opens the van ones for a van document', (
      tester,
    ) async {
      await pumpBlocked(tester, const [
        BlockedCredential(
          type: DocumentType.vehicleInspection,
          van: sprinterVan,
        ),
      ]);

      await tester.tap(find.text('Ver documentos'));
      await tester.pumpAndSettle();

      expect(calls, ['van docs van-sprinter']);
    });

    testWidgets('refused documents the app does not know get a generic text', (
      tester,
    ) async {
      await pumpBlocked(tester, const []);

      expect(find.text('Proposta não enviada'), findsOneWidget);
      expect(
        find.text(
          'Alguns documentos dependem de você. Confira seus documentos e '
          'envie a versão nova para poder mandar a proposta.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver documentos'));
      await tester.pumpAndSettle();

      expect(calls, ['personal docs']);
    });

    testWidgets('closing the sheet keeps the proposal', (tester) async {
      await pumpBlocked(tester, const [
        BlockedCredential(type: DocumentType.criminalRecord),
      ]);

      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      expect(find.text('Proposta não enviada'), findsNothing);
      expect(find.text('Nova proposta'), findsOneWidget);
      expect(calls, isEmpty);
    });
  });
}
