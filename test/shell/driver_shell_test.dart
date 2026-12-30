import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/core/ui/vanep_bottom_nav.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/onboarding_step.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/domain/repositories/driver_home_repository.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_central_tab.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_proposals_tab.dart';
import 'package:vanep_mobile/modules/profile/presentation/cubit/profile_summary_cubit.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';
import 'package:vanep_mobile/shell/driver_shell.dart';
import 'package:vanep_mobile/shell/push_proposal_opening.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import 'package:vanep_mobile/modules/notifications/presentation/pages/notifications_page.dart';

import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_assistants_page.dart';

import '../modules/auth/auth_fixtures.dart';
import '../modules/auth/presentation/auth_presentation_mocks.dart';
import '../modules/conversations/conversations_fixtures.dart';
import '../modules/conversations/conversations_mocks.dart';
import '../modules/driver_proposals/driver_proposals_mocks.dart';
import '../modules/profile/profile_mocks.dart';
import '../modules/push_notifications/push_notifications_fixtures.dart';
import '../modules/driver_van_central/driver_van_central_mocks.dart';
import '../modules/driver_van_central/driver_van_central_fixtures.dart';
import '../modules/notifications/notifications_doubles.dart';
import '../modules/negotiations/negotiations_fixtures.dart';
import 'shell_mocks.dart';

class _StubHomeRepository implements DriverHomeRepository {
  _StubHomeRepository(this.data);
  final DriverHomeData data;
  @override
  Future<DriverHomeData> load() async => data;
  @override
  Future<void> startTrip(String tripId) async {}
  @override
  Future<void> confirmStop(StopConfirmation confirmation) async {}
  @override
  Future<void> submitRegistration() async {}
}

class _CountingHomeRepository implements DriverHomeRepository {
  _CountingHomeRepository(this.data);
  DriverHomeData data;
  int loads = 0;
  @override
  Future<DriverHomeData> load() async {
    loads++;
    return data;
  }

  @override
  Future<void> startTrip(String tripId) async {}
  @override
  Future<void> confirmStop(StopConfirmation confirmation) async {}
  @override
  Future<void> submitRegistration() async {}
}

Widget harness(
  DriverHomeCubit cubit,
  AuthCubit authCubit,
  ProfileSummaryCubit profileSummaryCubit, {
  List<OnboardingStep> pendingSteps = const [],
  Future<void> Function(BuildContext)? openServiceAreas,
  ConversationsInboxCubit? conversationsCubit,
  Future<void> Function(BuildContext, Conversation)? openConversationChat,
  DriverNegotiationsCubit? negotiationsCubit,
  VanCentralCubit? vanCentralCubit,
  Future<void> Function(BuildContext, DriverVan)? openVanStudents,
  Future<void> Function(BuildContext, DriverVan)? openVanDocuments,
  Future<void> Function(BuildContext)? openProfessionalData,
  Future<void> Function(BuildContext)? openDocuments,
  Future<void> Function(BuildContext)? openVanRegistration,
  PushNavigationCubit? pushNavigationCubit,
  OpenPushChat? openPushChat,
  FindPushProposal? findProposal,
  Future<void> Function(BuildContext, String)? openNegotiation,
  Future<void> Function(BuildContext, String)? openContract,
}) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('pt'),
    home: MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: authCubit),
        BlocProvider<DriverHomeCubit>.value(value: cubit),
        BlocProvider<VanCentralCubit>.value(
          value: vanCentralCubit ?? readyVanCentralCubit(),
        ),
        BlocProvider<ProfileSummaryCubit>.value(value: profileSummaryCubit),
        BlocProvider<ConversationsInboxCubit>.value(
          value: conversationsCubit ?? readyConversationsCubit(),
        ),
        BlocProvider<DriverNegotiationsCubit>.value(
          value: negotiationsCubit ?? readyNegotiationsCubit(),
        ),
        BlocProvider<PushNavigationCubit>.value(
          value: pushNavigationCubit ?? PushNavigationCubit(),
        ),
      ],
      child: DriverShell(
        profile: FakeUserProfile(pendingOnboardingSteps: pendingSteps),
        openServiceAreas: openServiceAreas ?? (_) async {},
        openMyVans: (_) async {},
        openVanRegistration: openVanRegistration ?? (_) async {},
        openVanStudents: openVanStudents ?? (_, _) async {},
        openVanDocuments: openVanDocuments ?? (_, _) async {},
        openDocuments: openDocuments ?? (_) async {},
        openPersonalData: (_) async {},
        openPersonalAddress: (_) async {},
        openProfessionalData: openProfessionalData ?? (_) async {},
        openConversationChat: openConversationChat ?? (_, _) async {},
        proposalsActions: DriverProposalsTabActions(
          onOpenNegotiation: (_) async {},
          onOpenContract: (_) async {},
          onOpenContractGroup: (_) async {},
        ),
        openPushChat: openPushChat ?? (_, _, _) async {},
        findProposal: findProposal ?? (_) async => Ok(TestProposal()),
        openNegotiation: openNegotiation ?? (_, _) async {},
        openContract: openContract ?? (_, _) async {},
      ),
    ),
  );
}

VanCentralCubit readyVanCentralCubit() {
  final cubit = MockVanCentralCubit();
  whenListen(
    cubit,
    const Stream<VanCentralState>.empty(),
    initialState: const VanCentralState(
      status: VanCentralStatus.loaded,
      vans: [firstVan],
      occupancy: testOccupancy,
    ),
  );
  when(() => cubit.refresh()).thenAnswer((_) async {});
  return cubit;
}

VanCentralCubit centralCubitWithoutVans() {
  final cubit = MockVanCentralCubit();
  whenListen(
    cubit,
    const Stream<VanCentralState>.empty(),
    initialState: const VanCentralState(status: VanCentralStatus.loaded),
  );
  when(() => cubit.refresh()).thenAnswer((_) async {});
  return cubit;
}

List<String> bottomNavLabels(WidgetTester tester) {
  final nav = tester.widget<VanepBottomNav>(find.byType(VanepBottomNav));
  return [for (final item in nav.items) item.label];
}

void main() {
  late DriverHomeCubit cubit;
  late MockAuthCubit authCubit;
  late MockProfileSummaryCubit profileSummaryCubit;

  setUp(() {
    cubit = DriverHomeCubit()..seedToday(shiftStartTime: '6h00');
    authCubit = MockAuthCubit();
    profileSummaryCubit = MockProfileSummaryCubit();
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    when(() => authCubit.refreshSessionProfile()).thenAnswer((_) async {});
    when(() => profileSummaryCubit.refresh(any())).thenAnswer((_) async {});
  });

  tearDown(() => cubit.close());

  testWidgets('starts on the home tab with the greeting', (tester) async {
    await tester.pumpWidget(harness(cubit, authCubit, profileSummaryCubit));

    expect(find.text('Olá, Ana!'), findsOneWidget);
  });

  testWidgets('bottom bar offers home, vans, proposals and messages', (
    tester,
  ) async {
    await tester.pumpWidget(harness(cubit, authCubit, profileSummaryCubit));

    expect(bottomNavLabels(tester), [
      'Início',
      'Vans',
      'Propostas',
      'Mensagens',
    ]);
  });

  testWidgets('switches to the Vans tab showing the vans hub', (tester) async {
    await tester.pumpWidget(harness(cubit, authCubit, profileSummaryCubit));

    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();

    expect(find.byType(VanCentralTab), findsOneWidget);
    expect(find.text('Vans'), findsWidgets);
  });

  testWidgets('where you operate opens service areas', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      harness(
        cubit,
        authCubit,
        profileSummaryCubit,
        vanCentralCubit: centralCubitWithoutVans(),
        openServiceAreas: (_) async => opened = true,
      ),
    );

    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Áreas de atendimento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Áreas de atendimento'));
    await tester.pumpAndSettle();

    expect(opened, isTrue);
  });

  testWidgets('the Propostas tab loads and shows the negotiations', (
    tester,
  ) async {
    final negotiationsCubit = readyNegotiationsCubit();
    await tester.pumpWidget(
      harness(
        cubit,
        authCubit,
        profileSummaryCubit,
        negotiationsCubit: negotiationsCubit,
      ),
    );

    await tester.tap(find.bySemanticsLabel('Propostas'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverProposalsTab), findsOneWidget);
    expect(find.text('Negociações'), findsOneWidget);
    expect(find.text('Theo e Alice'), findsOneWidget);
    expect(find.text('Em breve'), findsNothing);
    verify(() => negotiationsCubit.load()).called(1);
  });

  testWidgets(
    'students opens the selected van and refreshes the hub on return',
    (tester) async {
      final centralCubit = readyVanCentralCubit();
      final opened = <DriverVan>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          vanCentralCubit: centralCubit,
          openVanStudents: (_, van) async => opened.add(van),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Vans'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Alunos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alunos'));
      await tester.pumpAndSettle();

      expect(opened, [firstVan]);
      expect(find.byType(VanepComingSoonPage), findsNothing);
      verify(() => centralCubit.refresh()).called(1);
    },
  );

  testWidgets(
    'van documents opens the selected van and refreshes the hub on return',
    (tester) async {
      final centralCubit = readyVanCentralCubit();
      final opened = <DriverVan>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          vanCentralCubit: centralCubit,
          openVanDocuments: (_, van) async => opened.add(van),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Vans'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Documentos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Documentos'));
      await tester.pumpAndSettle();

      expect(opened, [firstVan]);
      expect(find.byType(VanepComingSoonPage), findsNothing);
      verify(() => centralCubit.refresh()).called(1);
    },
  );

  testWidgets('the menu button opens the account drawer and refreshes it', (
    tester,
  ) async {
    await tester.pumpWidget(harness(cubit, authCubit, profileSummaryCubit));

    await tester.tap(find.byTooltip('Abrir menu'));
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('Dados profissionais'), findsOneWidget);
    verify(() => authCubit.refreshSessionProfile()).called(1);
    verify(() => profileSummaryCubit.refresh(any())).called(1);
  });

  testWidgets(
    'professional data opens from the menu and refreshes the van central',
    (tester) async {
      final centralCubit = readyVanCentralCubit();
      var opened = 0;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          vanCentralCubit: centralCubit,
          openProfessionalData: (_) async => opened++,
        ),
      );

      await tester.tap(find.byTooltip('Abrir menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dados profissionais'));
      await tester.pumpAndSettle();

      expect(opened, 1);
      verify(() => centralCubit.refresh()).called(1);
    },
  );

  testWidgets('the Mensagens tab loads the conversations and opens a chat', (
    tester,
  ) async {
    final conversationsCubit = readyConversationsCubit([testConversation]);
    final opened = <Conversation>[];
    await tester.pumpWidget(
      harness(
        cubit,
        authCubit,
        profileSummaryCubit,
        conversationsCubit: conversationsCubit,
        openConversationChat: (_, conversation) async =>
            opened.add(conversation),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Mensagens'));
    await tester.pumpAndSettle();
    verify(() => conversationsCubit.loadConversations()).called(1);

    await tester.tap(find.text('Ana Cliente'));
    await tester.pumpAndSettle();

    expect(opened, [testConversation]);
  });

  testWidgets('the bell opens the notifications page', (tester) async {
    final notifications = registerNotificationsCubitDouble();
    await tester.pumpWidget(harness(cubit, authCubit, profileSummaryCubit));

    await tester.tap(find.byTooltip('Notificações'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
    verify(notifications.load).called(1);
  });

  testWidgets('no service areas banner, even with the step pending', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        cubit,
        authCubit,
        profileSummaryCubit,
        pendingSteps: const [OnboardingStep.serviceArea],
      ),
    );

    expect(find.text('Falta dizer onde você atende'), findsNothing);
    expect(find.text('Cadastrar agora'), findsNothing);
  });

  group('registration home', () {
    late DriverHomeCubit incompleteCubit;
    late _CountingHomeRepository repository;

    setUp(() {
      repository = _CountingHomeRepository(
        const DriverHomeData(
          registration: RegistrationStatus.incomplete,
          progress: RegistrationProgress(),
        ),
      );
      incompleteCubit = DriverHomeCubit(repository: repository);
    });

    tearDown(() => incompleteCubit.close());

    testWidgets('the Documents shortcut opens M0 and reloads the home', (
      tester,
    ) async {
      var opened = 0;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(
          incompleteCubit,
          authCubit,
          profileSummaryCubit,
          openDocuments: (_) async => opened++,
        ),
      );
      await tester.pumpAndSettle();
      final loadsBefore = repository.loads;

      await tester.tap(find.widgetWithText(OutlinedButton, 'Documentos'));
      await tester.pumpAndSettle();

      expect(opened, 1);
      expect(repository.loads, loadsBefore + 1);
    });

    testWidgets('Continuar opens the current step', (tester) async {
      var registrations = 0;
      await tester.pumpWidget(
        harness(
          incompleteCubit,
          authCubit,
          profileSummaryCubit,
          openVanRegistration: (_) async => registrations++,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sua van'));
      await tester.pumpAndSettle();

      expect(registrations, 2);
    });
  });

  group('push notification targets', () {
    testWidgets('a chat push pending before mount opens the chat', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit()
        ..openTarget(chatPushTarget);
      addTearDown(pushNavigationCubit.close);
      final openedChats = <ChatPushTarget>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          pushNavigationCubit: pushNavigationCubit,
          openPushChat: (_, target, _) async => openedChats.add(target),
        ),
      );
      await tester.pumpAndSettle();

      expect(openedChats, [chatPushTarget]);
      expect(pushNavigationCubit.state, isNull);
    });

    for (final target in const [ProposalPushTarget(), ContractPushTarget()]) {
      testWidgets('a ${target.runtimeType} opens the Propostas tab', (
        tester,
      ) async {
        final pushNavigationCubit = PushNavigationCubit();
        addTearDown(pushNavigationCubit.close);
        final negotiationsCubit = readyNegotiationsCubit();
        await tester.pumpWidget(
          harness(
            cubit,
            authCubit,
            profileSummaryCubit,
            negotiationsCubit: negotiationsCubit,
            pushNavigationCubit: pushNavigationCubit,
          ),
        );

        pushNavigationCubit.openTarget(target);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<VanepBottomNav>(find.byType(VanepBottomNav))
              .currentIndex,
          driverShellProposalsTabIndex,
        );
        expect(find.byType(DriverProposalsTab), findsOneWidget);
        verify(() => negotiationsCubit.load()).called(1);
      });
    }

    testWidgets('a service request push opens that negotiation', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final opened = <String>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          pushNavigationCubit: pushNavigationCubit,
          openNegotiation: (_, requestToken) async => opened.add(requestToken),
        ),
      );

      pushNavigationCubit.openTarget(
        const ServiceRequestPushTarget(requestToken: 'req-1'),
      );
      await tester.pumpAndSettle();

      expect(opened, ['req-1']);
    });

    testWidgets('a push about one proposal opens its negotiation', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final lookups = PendingProposalLookups();
      final opened = <String>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          pushNavigationCubit: pushNavigationCubit,
          findProposal: lookups.find,
          openNegotiation: (_, requestToken) async => opened.add(requestToken),
        ),
      );

      pushNavigationCubit.openTarget(
        const ProposalPushTarget(proposalToken: 'proposal-1'),
      );
      await tester.pump();
      lookups.resolve('proposal-1', requestToken: 'request-9');
      await tester.pumpAndSettle();

      expect(opened, ['request-9']);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final (failure, message) in const [
      (
        NegotiationNotFoundFailure(),
        'Esta negociação não está mais disponível.',
      ),
      (
        NegotiationNetworkFailure(),
        'Sem conexão. Confira a internet e tente de novo.',
      ),
    ]) {
      testWidgets('a proposal lookup with ${failure.runtimeType} explains it', (
        tester,
      ) async {
        final pushNavigationCubit = PushNavigationCubit();
        addTearDown(pushNavigationCubit.close);
        final lookups = PendingProposalLookups();
        final opened = <String>[];
        await tester.pumpWidget(
          harness(
            cubit,
            authCubit,
            profileSummaryCubit,
            pushNavigationCubit: pushNavigationCubit,
            findProposal: lookups.find,
            openNegotiation: (_, requestToken) async =>
                opened.add(requestToken),
          ),
        );

        pushNavigationCubit.openTarget(
          const ProposalPushTarget(proposalToken: 'proposal-1'),
        );
        await tester.pump();
        lookups.fail('proposal-1', failure);
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
        expect(opened, isEmpty);
        expect(
          tester
              .widget<VanepBottomNav>(find.byType(VanepBottomNav))
              .currentIndex,
          driverShellHomeTabIndex,
        );
      });
    }

    testWidgets('a later contract drops the pending proposal lookup', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final lookups = PendingProposalLookups();
      final negotiations = <String>[];
      final contracts = <String>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          pushNavigationCubit: pushNavigationCubit,
          findProposal: lookups.find,
          openNegotiation: (_, requestToken) async =>
              negotiations.add(requestToken),
          openContract: (_, contractToken) async =>
              contracts.add(contractToken),
        ),
      );

      pushNavigationCubit.openTarget(
        const ProposalPushTarget(proposalToken: 'proposal-1'),
      );
      await tester.pump();
      pushNavigationCubit.openTarget(
        const ContractPushTarget(contractToken: 'contract-1'),
      );
      await tester.pumpAndSettle();
      lookups.fail('proposal-1', const NegotiationNotFoundFailure());
      await tester.pumpAndSettle();

      expect(contracts, ['contract-1']);
      expect(negotiations, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    // A driver has no family invite screen: the link lands on the home.
    for (final target in const [
      DriverStatusPushTarget(),
      DriverDocumentsPushTarget(),
      FamilyInvitePushTarget(code: 'ABCDEFGHJKMN'),
      HomePushTarget(),
    ]) {
      testWidgets('a ${target.runtimeType} opens the home tab', (tester) async {
        final pushNavigationCubit = PushNavigationCubit();
        addTearDown(pushNavigationCubit.close);
        await tester.pumpWidget(
          harness(
            cubit,
            authCubit,
            profileSummaryCubit,
            negotiationsCubit: readyNegotiationsCubit(),
            pushNavigationCubit: pushNavigationCubit,
          ),
        );
        pushNavigationCubit.openTarget(const ProposalPushTarget());
        await tester.pumpAndSettle();

        pushNavigationCubit.openTarget(target);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<VanepBottomNav>(find.byType(VanepBottomNav))
              .currentIndex,
          driverShellHomeTabIndex,
        );
      });
    }

    testWidgets('a chat push opens from the root instead of stacking', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final openedChats = <ChatPushTarget>[];
      await tester.pumpWidget(
        harness(
          cubit,
          authCubit,
          profileSummaryCubit,
          pushNavigationCubit: pushNavigationCubit,
          openPushChat: (_, target, _) async => openedChats.add(target),
        ),
      );
      unawaited(
        Navigator.of(tester.element(find.byType(DriverShell))).push(
          MaterialPageRoute<void>(builder: (_) => const Text('Open chat')),
        ),
      );
      await tester.pumpAndSettle();

      pushNavigationCubit.openTarget(chatPushTarget);
      await tester.pumpAndSettle();

      expect(find.text('Open chat'), findsNothing);
      expect(openedChats, [chatPushTarget]);
    });
  });

  testWidgets(
    'the students entries on home open the list of the selected van',
    (tester) async {
      final repository = _CountingHomeRepository(
        const DriverHomeData(registration: RegistrationStatus.approved),
      );
      final approvedCubit = DriverHomeCubit(repository: repository);
      addTearDown(approvedCubit.close);
      final centralCubit = readyVanCentralCubit();
      final opened = <DriverVan>[];

      await tester.pumpWidget(
        harness(
          approvedCubit,
          authCubit,
          profileSummaryCubit,
          vanCentralCubit: centralCubit,
          openVanStudents: (_, van) async => opened.add(van),
        ),
      );
      await tester.pumpAndSettle();
      final loadsBefore = repository.loads;

      for (final entry in ['Adicionar alunos', 'Alunos']) {
        await tester.ensureVisible(find.text(entry));
        await tester.pumpAndSettle();
        await tester.tap(find.text(entry));
        await tester.pumpAndSettle();
      }

      expect(opened, [firstVan, firstVan]);
      expect(find.byType(VanepComingSoonPage), findsNothing);
      expect(repository.loads, loadsBefore + 2);
      verify(() => centralCubit.refresh()).called(2);
    },
  );

  testWidgets('the students shortcut waits for vans that are not loaded yet', (
    tester,
  ) async {
    final approvedCubit = DriverHomeCubit(
      repository: _StubHomeRepository(
        const DriverHomeData(registration: RegistrationStatus.approved),
      ),
    );
    addTearDown(approvedCubit.close);
    final centralCubit = MockVanCentralCubit();
    whenListen(
      centralCubit,
      const Stream<VanCentralState>.empty(),
      initialState: const VanCentralState(),
    );
    when(() => centralCubit.refresh()).thenAnswer((_) async {
      when(() => centralCubit.state).thenReturn(
        const VanCentralState(
          status: VanCentralStatus.loaded,
          vans: [firstVan],
        ),
      );
    });
    final opened = <DriverVan>[];

    await tester.pumpWidget(
      harness(
        approvedCubit,
        authCubit,
        profileSummaryCubit,
        vanCentralCubit: centralCubit,
        openVanStudents: (_, van) async => opened.add(van),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Adicionar alunos'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Adicionar alunos'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(opened, [firstVan]);
  });

  testWidgets('without a van the students shortcut leads to the Vans tab', (
    tester,
  ) async {
    final approvedCubit = DriverHomeCubit(
      repository: _StubHomeRepository(
        const DriverHomeData(registration: RegistrationStatus.approved),
      ),
    );
    addTearDown(approvedCubit.close);
    final opened = <DriverVan>[];

    await tester.pumpWidget(
      harness(
        approvedCubit,
        authCubit,
        profileSummaryCubit,
        vanCentralCubit: centralCubitWithoutVans(),
        openVanStudents: (_, van) async => opened.add(van),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Adicionar alunos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar alunos'));
    await tester.pumpAndSettle();

    expect(opened, isEmpty);
    expect(find.text('Cadastre sua van'), findsOneWidget);
  });

  testWidgets('the Auxiliares shortcut on home opens the assistant team', (
    tester,
  ) async {
    final approvedCubit = DriverHomeCubit(
      repository: _StubHomeRepository(
        const DriverHomeData(registration: RegistrationStatus.approved),
      ),
    );
    addTearDown(approvedCubit.close);
    final centralCubit = readyVanCentralCubit();

    await tester.pumpWidget(
      harness(
        approvedCubit,
        authCubit,
        profileSummaryCubit,
        vanCentralCubit: centralCubit,
      ),
    );
    await tester.pumpAndSettle();

    final shortcut = find.text('Auxiliares');
    await tester.scrollUntilVisible(
      shortcut,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(shortcut);
    await tester.pumpAndSettle();
    await tester.tap(shortcut);
    await tester.pumpAndSettle();

    expect(find.byType(VanAssistantsPage), findsOneWidget);
    expect(find.byType(VanepComingSoonPage), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    verify(() => centralCubit.refresh()).called(1);
  });
}
