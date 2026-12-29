import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_bottom_nav.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_state.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_state.dart';
import 'package:vanep_mobile/modules/profile/presentation/cubit/profile_summary_cubit.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_datasource.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_home/presentation/cubit/client_home_cubit.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/today_section.dart';
import 'package:vanep_mobile/modules/client_home/presentation/cubit/client_home_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_cubit.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';
import 'package:vanep_mobile/shell/client_shell.dart';
import 'package:vanep_mobile/shell/push_proposal_opening.dart';

import 'package:vanep_mobile/modules/notifications/presentation/pages/notifications_page.dart';

import '../modules/auth/auth_fixtures.dart';
import '../modules/auth/presentation/auth_presentation_mocks.dart';
import '../modules/client_home/client_home_fixtures.dart';
import '../modules/client_home/client_home_mocks.dart';
import '../modules/client_vans/fixtures/client_vans_fixture.dart';
import '../modules/client_vans/mocks/client_vans_mocks.dart';
import '../modules/conversations/conversations_fixtures.dart';
import '../modules/conversations/conversations_mocks.dart';
import '../modules/dependents/dependents_mocks.dart';
import '../modules/dependents/presentation/dependents_page_harness.dart';
import '../modules/drivers/drivers_fixtures.dart';
import '../modules/drivers/presentation/drivers_presentation_mocks.dart';
import '../modules/profile/profile_mocks.dart';
import '../modules/push_notifications/push_notifications_fixtures.dart';
import '../modules/notifications/notifications_doubles.dart';
import '../modules/negotiations/negotiations_fixtures.dart';
import 'shell_mocks.dart';

class MockDriverSearchCubit extends MockCubit<DriverSearchState>
    implements DriverSearchCubit {}

class MockPlaceAutocompleteDataSource extends Mock
    implements PlaceAutocompleteDataSource {}

PlaceAutocompleteController buildAutocomplete() {
  final datasource = MockPlaceAutocompleteDataSource();
  when(() => datasource.findSuggestions(any(), any()))
      .thenAnswer((_) async => const Ok([]));
  return PlaceAutocompleteController(datasource: datasource);
}

Widget _harness(
  DriversCubit driversCubit,
  AuthCubit authCubit,
  ProfileSummaryCubit profileSummaryCubit,
  DependentsCubit dependentsCubit,
  ConversationsInboxCubit conversationsCubit,
  ClientHomeCubit clientHomeCubit,
  ClientVansCubit clientVansCubit,
  Future<void> Function(BuildContext)? openDriverSearch,
  Future<void> Function(BuildContext, Conversation)? openConversationChat, {
  PushNavigationCubit? pushNavigationCubit,
  OpenPushChat? openPushChat,
  FindPushProposal? findProposal,
  Future<void> Function(BuildContext, String)? openNegotiation,
  Future<void> Function(BuildContext)? openClientProposals,
  Future<void> Function(BuildContext)? openFamilyInvite,
  Future<void> Function(BuildContext)? openClientContracts,
  Future<void> Function(BuildContext, String)? openContract,
  Future<void> Function(BuildContext)? openPersonalData,
  Future<void> Function(BuildContext)? openVanepSupport,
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
        BlocProvider<DriversCubit>.value(value: driversCubit),
        BlocProvider<ProfileSummaryCubit>.value(value: profileSummaryCubit),
        BlocProvider<DependentsCubit>.value(value: dependentsCubit),
        BlocProvider<ConversationsInboxCubit>.value(value: conversationsCubit),
        BlocProvider<ClientHomeCubit>.value(value: clientHomeCubit),
        BlocProvider<ClientVansCubit>.value(value: clientVansCubit),
        BlocProvider<PushNavigationCubit>.value(
          value: pushNavigationCubit ?? PushNavigationCubit(),
        ),
      ],
      child: ClientShell(
        openDriverProfile: (_, _) async {},
        profile: const FakeUserProfile(),
        openDriverSearch: openDriverSearch ?? (_) async {},
        openConversationChat: openConversationChat ?? (_, _) async {},
        openClientProposals: openClientProposals ?? (_) async {},
        openClientContracts: openClientContracts ?? (_) async {},
        openFamilyInvite: openFamilyInvite ?? (_) async {},
        openProposalDetail: (_, _) async {},
        openNegotiationChat: (_, _) async {},
        openPushChat: openPushChat ?? (_, _, _) async {},
        openContract: openContract ?? (_, _) async {},
        openPersonalData: openPersonalData ?? (_) async {},
        openVanepSupport: openVanepSupport ?? (_) async {},
        findProposal: findProposal ?? (_) async => Ok(TestProposal()),
        openNegotiation: openNegotiation ?? (_, _) async {},
      ),
    ),
  );
}

List<String> bottomNavLabels(WidgetTester tester) {
  final nav = tester.widget<VanepBottomNav>(find.byType(VanepBottomNav));
  return [for (final item in nav.items) item.label];
}

void main() {
  late MockDriversCubit driversCubit;
  late MockAuthCubit authCubit;
  late MockProfileSummaryCubit profileSummaryCubit;
  late MockDependentsCubit dependentsCubit;
  late MockConversationsInboxCubit conversationsCubit;
  late MockClientHomeCubit clientHomeCubit;
  late MockClientVansCubit clientVansCubit;

  Widget harness({
    Future<void> Function(BuildContext)? openDriverSearch,
    Future<void> Function(BuildContext, Conversation)? openConversationChat,
    PushNavigationCubit? pushNavigationCubit,
    OpenPushChat? openPushChat,
    Future<void> Function(BuildContext)? openClientProposals,
    Future<void> Function(BuildContext)? openFamilyInvite,
    FindPushProposal? findProposal,
    Future<void> Function(BuildContext, String)? openNegotiation,
    Future<void> Function(BuildContext, String)? openContract,
    Future<void> Function(BuildContext)? openPersonalData,
    Future<void> Function(BuildContext)? openVanepSupport,
  }) {
    return _harness(
      driversCubit,
      authCubit,
      profileSummaryCubit,
      dependentsCubit,
      conversationsCubit,
      clientHomeCubit,
      clientVansCubit,
      openDriverSearch,
      openConversationChat,
      pushNavigationCubit: pushNavigationCubit,
      openPushChat: openPushChat,
      openClientProposals: openClientProposals,
      openFamilyInvite: openFamilyInvite,
      findProposal: findProposal,
      openNegotiation: openNegotiation,
      openContract: openContract,
      openPersonalData: openPersonalData,
      openVanepSupport: openVanepSupport,
    );
  }

  setUpAll(() {
    registerFallbackValue(UserType.client);
    registerDependentWidgetFallbacks();
  });

  setUp(() {
    driversCubit = MockDriversCubit();
    authCubit = MockAuthCubit();
    profileSummaryCubit = MockProfileSummaryCubit();
    dependentsCubit = MockDependentsCubit();
    conversationsCubit = readyConversationsCubit([testConversation]);
    clientHomeCubit = MockClientHomeCubit();
    clientVansCubit = MockClientVansCubit();
    whenListen(
      clientVansCubit,
      const Stream<ClientVansState>.empty(),
      initialState: const ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [],
      ),
    );
    when(clientVansCubit.loadVans).thenAnswer((_) async {});
    when(() => clientVansCubit.isClosed).thenReturn(false);
    whenListen(
      clientHomeCubit,
      const Stream<ClientHomeState>.empty(),
      initialState: ClientHomeState(
        status: ClientHomeStatus.ready,
        home: testClientHome(),
      ),
    );
    when(clientHomeCubit.loadHome).thenAnswer((_) async {});
    whenListen(
      driversCubit,
      const Stream<DriversState>.empty(),
      initialState: const DriversState(
        status: DriversStatus.loaded,
        drivers: testRecentDrivers,
      ),
    );
    whenListen(
      authCubit,
      const Stream<AuthState>.empty(),
      initialState: const AuthUnauthenticated(),
    );
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    whenListen(
      dependentsCubit,
      const Stream<DependentsState>.empty(),
      initialState: const DependentsState(status: DependentsStatus.ready),
    );
    when(authCubit.refreshSessionProfile).thenAnswer((_) async {});
    when(() => profileSummaryCubit.refresh(any())).thenAnswer((_) async {});
    when(dependentsCubit.loadDependents).thenAnswer((_) async {});
  });

  testWidgets('starts on the home tab with the greeting', (tester) async {
    await tester.pumpWidget(harness());

    expect(find.text('Olá, Ana!'), findsOneWidget);
    verifyNever(() => profileSummaryCubit.refresh(any()));
    verifyNever(authCubit.refreshSessionProfile);
  });

  testWidgets('bottom bar offers home, vans, messages and dependents', (
    tester,
  ) async {
    await tester.pumpWidget(harness());

    expect(bottomNavLabels(tester), [
      'Início',
      'Vans',
      'Mensagens',
      'Dependentes',
    ]);
  });

  testWidgets('home shows the no linked van state without the search', (
    tester,
  ) async {
    await tester.pumpWidget(harness());

    expect(find.text('Nenhuma van vinculada'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('find a van on home opens the search directly', (tester) async {
    var opened = 0;
    await tester.pumpWidget(harness(openDriverSearch: (_) async => opened++));

    await tester.tap(find.text('Procurar van'));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(find.text('Nenhuma van vinculada'), findsOneWidget);
  });

  testWidgets('the Mensagens tab lists the client conversations by driver', (
    tester,
  ) async {
    final opened = <Conversation>[];
    await tester.pumpWidget(
      harness(
        openConversationChat: (_, conversation) async =>
            opened.add(conversation),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Mensagens'));
    await tester.pumpAndSettle();
    verify(() => conversationsCubit.loadConversations()).called(1);

    expect(find.text('Carlos Motorista'), findsOneWidget);
    expect(find.text('Ana Cliente'), findsNothing);

    await tester.tap(find.text('Carlos Motorista'));
    await tester.pumpAndSettle();

    expect(opened, [testConversation]);
  });

  testWidgets('tapping the vans search field opens the search page', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      harness(openDriverSearch: (_) async => opened = true),
    );
    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buscar vans'));
    await tester.pumpAndSettle();

    expect(opened, isTrue);
  });

  testWidgets('the Vans tab shows the van and allows chatting with driver', (
    tester,
  ) async {
    conversationsCubit = readyConversationsCubit([
      const TestConversation(
        token: 'conv-driver-test-01',
        driverToken: 'driver-of-link-van-test-01',
        driverName: 'Carlos Souza',
      ),
    ]);
    whenListen(
      clientVansCubit,
      const Stream<ClientVansState>.empty(),
      initialState: ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [testClientVan],
      ),
    );

    final opened = <Conversation>[];
    await tester.pumpWidget(
      harness(
        openConversationChat: (_, conversation) async =>
            opened.add(conversation),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();

    expect(find.text('SDF4E21'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Conversar com motorista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conversar com motorista'));
    await tester.pumpAndSettle();

    expect(opened, isNotEmpty);
    expect(opened.first.token, 'conv-driver-test-01');
    expect(opened.first.driverToken, 'driver-of-link-van-test-01');
  });

  testWidgets(
    'does not fall back to van token or driver name match when conversation is absent',
    (tester) async {
      conversationsCubit = readyConversationsCubit([
        const TestConversation(
          token: 'conv-other-driver',
          driverToken: 'other-driver-token',
          driverName: 'Carlos Souza',
        ),
      ]);
      whenListen(
        clientVansCubit,
        const Stream<ClientVansState>.empty(),
        initialState: ClientVansState(
          status: ClientVansStatus.loaded,
          vans: [testClientVan],
        ),
      );

      final opened = <Conversation>[];
      await tester.pumpWidget(
        harness(
          openConversationChat: (_, conversation) async =>
              opened.add(conversation),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Vans'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byTooltip('Conversar com motorista'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Conversar com motorista'));
      await tester.pumpAndSettle();

      expect(opened, isEmpty);
      expect(
        find.text('Ainda não há uma conversa iniciada com este motorista.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('the van opens its contract', (tester) async {
    whenListen(
      clientVansCubit,
      const Stream<ClientVansState>.empty(),
      initialState: ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [testVanAwaitingYou(deadlineAt: DateTime(2100))],
      ),
    );
    final opened = <String>[];
    await tester.pumpWidget(
      harness(
        openContract: (_, contractToken) async => opened.add(contractToken),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Revisar e assinar'));
    await tester.pumpAndSettle();

    expect(opened, ['contract-of-link-2']);
  });

  testWidgets('a refused email leads to the personal data and the support', (
    tester,
  ) async {
    whenListen(
      clientVansCubit,
      const Stream<ClientVansState>.empty(),
      initialState: ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [testVanWithEmailProblem()],
      ),
    );
    final opened = <String>[];
    await tester.pumpWidget(
      harness(
        openPersonalData: (_) async => opened.add('personal data'),
        openVanepSupport: (_) async => opened.add('support'),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver dados pessoais'));
    await tester.tap(find.text('Falar com o suporte'));
    await tester.pumpAndSettle();

    expect(opened, ['personal data', 'support']);
  });

  testWidgets('the menu button opens the account drawer and refreshes it', (
    tester,
  ) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.byTooltip('Abrir menu'));
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('Ana Motorista'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    verify(authCubit.refreshSessionProfile).called(1);
    verify(() => profileSummaryCubit.refresh(UserType.driver)).called(1);
  });

  testWidgets('closing the drawer does not refresh again', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.byTooltip('Abrir menu'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(780, 300));
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsNothing);
    verify(authCubit.refreshSessionProfile).called(1);
  });

  testWidgets('the bell opens the notifications page', (tester) async {
    final notifications = registerNotificationsCubitDouble();
    await tester.pumpWidget(harness());

    await tester.tap(find.byTooltip('Notificações'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsPage), findsOneWidget);
    verify(notifications.load).called(1);
  });

  testWidgets('dependents load only when their tab is selected', (
    tester,
  ) async {
    await tester.pumpWidget(harness());

    verifyNever(dependentsCubit.loadDependents);

    await tester.tap(find.bySemanticsLabel('Dependentes'));
    await tester.pumpAndSettle();

    expect(find.text('Gerencie quem viaja na van'), findsOneWidget);
    verify(dependentsCubit.loadDependents).called(1);

    await tester.tap(find.bySemanticsLabel('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Dependentes'));
    await tester.pumpAndSettle();

    verify(dependentsCubit.loadDependents).called(1);
  });

  testWidgets('returning to the home tab reloads the home', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.bySemanticsLabel('Vans'));
    await tester.pumpAndSettle();
    verifyNever(clientHomeCubit.loadHome);

    await tester.tap(find.bySemanticsLabel('Início'));
    await tester.pumpAndSettle();

    verify(clientHomeCubit.loadHome).called(1);
  });

  testWidgets('the dependents step on home opens the Dependentes tab', (
    tester,
  ) async {
    whenListen(
      clientHomeCubit,
      const Stream<ClientHomeState>.empty(),
      initialState: ClientHomeState(
        status: ClientHomeStatus.ready,
        home: testClientHome(
          today: const FirstStepsSection(
            hasAddress: true,
            hasDependents: false,
          ),
        ),
      ),
    );
    await tester.pumpWidget(harness());

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Gerencie quem viaja na van'), findsOneWidget);
    verify(dependentsCubit.loadDependents).called(1);
  });

  group('push notification targets', () {
    testWidgets('a chat push opens the chat', (tester) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final openedChats = <ChatPushTarget>[];
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openPushChat: (_, target, _) async => openedChats.add(target),
        ),
      );

      pushNavigationCubit.openTarget(chatPushTarget);
      await tester.pumpAndSettle();

      expect(openedChats, [chatPushTarget]);
    });

    testWidgets('a proposal push opens the proposals list', (tester) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      var proposalsOpened = 0;
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openClientProposals: (_) async => proposalsOpened++,
        ),
      );

      pushNavigationCubit.openTarget(const ProposalPushTarget());
      await tester.pumpAndSettle();

      expect(proposalsOpened, 1);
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
        var proposalsOpened = 0;
        await tester.pumpWidget(
          harness(
            pushNavigationCubit: pushNavigationCubit,
            findProposal: lookups.find,
            openNegotiation: (_, requestToken) async =>
                opened.add(requestToken),
            openClientProposals: (_) async => proposalsOpened++,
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
        expect(proposalsOpened, 0);
      });
    }

    testWidgets('a later proposal replaces the one still being looked up', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final lookups = PendingProposalLookups();
      final opened = <String>[];
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          findProposal: lookups.find,
          openNegotiation: (_, requestToken) async => opened.add(requestToken),
        ),
      );

      pushNavigationCubit.openTarget(
        const ProposalPushTarget(proposalToken: 'proposal-1'),
      );
      await tester.pump();
      pushNavigationCubit.openTarget(
        const ProposalPushTarget(proposalToken: 'proposal-2'),
      );
      await tester.pump();
      lookups.resolve('proposal-2', requestToken: 'request-2');
      lookups.resolve('proposal-1', requestToken: 'request-1');
      await tester.pumpAndSettle();

      expect(opened, ['request-2']);
    });

    for (final target in const [
      chatPushTarget,
      ContractPushTarget(contractToken: 'contract-1'),
      ContractPushTarget(),
      ServiceRequestPushTarget(requestToken: 'request-2'),
      HomePushTarget(),
    ]) {
      testWidgets('a ${target.runtimeType} drops the pending proposal lookup '
          '${target.props}', (tester) async {
        final pushNavigationCubit = PushNavigationCubit();
        addTearDown(pushNavigationCubit.close);
        final lookups = PendingProposalLookups();
        final opened = <String>[];
        await tester.pumpWidget(
          harness(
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
        pushNavigationCubit.openTarget(target);
        await tester.pumpAndSettle();
        lookups.resolve('proposal-1', requestToken: 'request-1');
        await tester.pumpAndSettle();

        expect(opened, isNot(contains('request-1')));
        expect(find.byType(SnackBar), findsNothing);
      });
    }

    testWidgets('a later target tells the chat still being looked up', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final replacedChecks = <bool Function()>[];
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openPushChat: (_, _, isReplaced) async =>
              replacedChecks.add(isReplaced),
        ),
      );

      pushNavigationCubit.openTarget(chatPushTarget);
      await tester.pumpAndSettle();
      expect(replacedChecks.single(), isFalse);

      pushNavigationCubit.openTarget(
        const ContractPushTarget(contractToken: 'contract-1'),
      );
      await tester.pumpAndSettle();

      expect(replacedChecks.single(), isTrue);
    });

    testWidgets('a lookup that ends after the shell is gone does nothing', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final lookups = PendingProposalLookups();
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          findProposal: lookups.find,
        ),
      );

      pushNavigationCubit.openTarget(
        const ProposalPushTarget(proposalToken: 'proposal-1'),
      );
      await tester.pump();
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      lookups.fail('proposal-1', const NegotiationNetworkFailure());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a contract push opens that contract', (tester) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final opened = <String>[];
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openContract: (_, contractToken) async => opened.add(contractToken),
        ),
      );

      pushNavigationCubit.openTarget(
        const ContractPushTarget(contractToken: 'contract-1'),
      );
      await tester.pumpAndSettle();

      expect(opened, ['contract-1']);
    });

    testWidgets('a contract push opens the Vans tab', (tester) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      await tester.pumpWidget(
        harness(pushNavigationCubit: pushNavigationCubit),
      );

      pushNavigationCubit.openTarget(const ContractPushTarget());
      await tester.pumpAndSettle();

      expect(
        tester.widget<VanepBottomNav>(find.byType(VanepBottomNav)).currentIndex,
        clientShellVansTabIndex,
      );
    });

    testWidgets('a service request push opens that negotiation', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final opened = <String>[];
      var proposalsOpened = 0;
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openNegotiation: (_, requestToken) async => opened.add(requestToken),
          openClientProposals: (_) async => proposalsOpened++,
        ),
      );

      pushNavigationCubit.openTarget(
        const ServiceRequestPushTarget(requestToken: 'req-1'),
      );
      await tester.pumpAndSettle();

      expect(opened, ['req-1']);
      expect(proposalsOpened, 0);
    });

    testWidgets('a family invite link opens the family invite', (tester) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      var proposalsOpened = 0;
      var invitesOpened = 0;
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openClientProposals: (_) async => proposalsOpened++,
          openFamilyInvite: (_) async => invitesOpened++,
        ),
      );

      pushNavigationCubit.openTarget(
        const FamilyInvitePushTarget(code: 'ABCDEFGHJKMN'),
      );
      await tester.pumpAndSettle();

      expect(invitesOpened, 1);
      expect(proposalsOpened, 0);
    });

    for (final target in const [
      DriverStatusPushTarget(),
      DriverDocumentsPushTarget(),
      HomePushTarget(),
    ]) {
      testWidgets('a ${target.runtimeType} opens the home tab', (tester) async {
        final pushNavigationCubit = PushNavigationCubit();
        addTearDown(pushNavigationCubit.close);
        await tester.pumpWidget(
          harness(pushNavigationCubit: pushNavigationCubit),
        );
        pushNavigationCubit.openTarget(const ContractPushTarget());
        await tester.pumpAndSettle();

        pushNavigationCubit.openTarget(target);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<VanepBottomNav>(find.byType(VanepBottomNav))
              .currentIndex,
          clientShellHomeTabIndex,
        );
      });
    }

    testWidgets('a target opens from the root instead of stacking', (
      tester,
    ) async {
      final pushNavigationCubit = PushNavigationCubit();
      addTearDown(pushNavigationCubit.close);
      final openedChats = <ChatPushTarget>[];
      await tester.pumpWidget(
        harness(
          pushNavigationCubit: pushNavigationCubit,
          openPushChat: (_, target, _) async => openedChats.add(target),
        ),
      );
      unawaited(
        Navigator.of(tester.element(find.byType(ClientShell))).push(
          MaterialPageRoute<void>(builder: (_) => const Text('Open chat')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open chat'), findsOneWidget);

      pushNavigationCubit.openTarget(chatPushTarget);
      await tester.pumpAndSettle();

      expect(find.text('Open chat'), findsNothing);
      expect(openedChats, [chatPushTarget]);
    });
  });
}
