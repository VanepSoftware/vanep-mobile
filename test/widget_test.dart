import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/modules/assistant/presentation/guards/assistant_route_guard.dart';

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/login_page.dart';
import 'package:vanep_mobile/modules/client_home/presentation/cubit/client_home_cubit.dart';
import 'package:vanep_mobile/modules/client_home/presentation/cubit/client_home_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_state.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_state.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_datasource.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_cubit.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_state.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_van_selector_cubit.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_van_selector_state.dart';
import 'package:vanep_mobile/modules/profile/presentation/cubit/profile_summary_cubit.dart';
import 'package:vanep_mobile/shell/assistant_shell.dart';
import 'package:vanep_mobile/shell/client_shell.dart';
import 'package:vanep_mobile/shell/driver_shell.dart';

import 'modules/auth/auth_fixtures.dart';
import 'modules/auth/presentation/auth_presentation_mocks.dart';
import 'modules/client_home/client_home_fixtures.dart';
import 'modules/client_home/client_home_mocks.dart';
import 'modules/dependents/dependents_mocks.dart';
import 'modules/conversations/conversations_mocks.dart';
import 'modules/driver_proposals/driver_proposals_mocks.dart';
import 'modules/drivers/drivers_fixtures.dart';
import 'modules/drivers/presentation/drivers_presentation_mocks.dart';
import 'modules/profile/profile_mocks.dart';
import 'modules/driver_van_central/driver_van_central_mocks.dart';
import 'modules/assistant/mocks/assistant_mocks.dart'
    show registerFakeAssistantTabs;

Widget _harness(AuthCubit cubit) {
  return MaterialApp(
    navigatorObservers: [
      AssistantRouteGuard(
        isAssistant: () {
          final state = cubit.state;
          return state is AuthAuthenticated &&
              state.session.profile.type == UserType.assistant;
        },
      ),
    ],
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
        BlocProvider<AuthCubit>.value(value: cubit),
        BlocProvider<PushNavigationCubit>(create: (_) => PushNavigationCubit()),
      ],
      child: const AuthGate(),
    ),
  );
}

class MockDriverSearchCubit extends MockCubit<DriverSearchState>
    implements DriverSearchCubit {}

class MockPlaceAutocompleteDataSource extends Mock
    implements PlaceAutocompleteDataSource {}

class MockClientVansCubit extends MockCubit<ClientVansState>
    implements ClientVansCubit {}

class MockAssistantVanSelectorCubit extends MockCubit<AssistantVanSelectorState>
    implements AssistantVanSelectorCubit {}

void registerVanCentralCubit() {
  final vanCentralCubit = MockVanCentralCubit();
  whenListen(
    vanCentralCubit,
    const Stream<VanCentralState>.empty(),
    initialState: const VanCentralState(status: VanCentralStatus.loaded),
  );
  when(() => vanCentralCubit.load()).thenAnswer((_) async {});
  getIt.registerFactory<VanCentralCubit>(() => vanCentralCubit);
}

void main() {
  late MockAuthCubit cubit;
  late StreamController<void> changes;

  setUp(() {
    cubit = MockAuthCubit();
    changes = StreamController<void>.broadcast();
    registerNegotiationChanges(getIt, changes.stream);
  });

  tearDown(() async {
    await getIt.reset();
    await changes.close();
  });

  testWidgets('shows the splash while the session is unknown', (tester) async {
    when(() => cubit.state).thenReturn(const AuthUnknown());
    whenListen(
      cubit,
      const Stream<AuthState>.empty(),
      initialState: const AuthUnknown(),
    );

    await tester.pumpWidget(_harness(cubit));

    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('shows the login screen when unauthenticated', (tester) async {
    final loginCubit = MockLoginCubit();
    whenListen(
      loginCubit,
      const Stream<LoginState>.empty(),
      initialState: const LoginState(),
    );
    getIt.registerFactoryParam<LoginCubit, StartSession, void>(
      (_, _) => loginCubit,
    );
    when(() => cubit.state).thenReturn(const AuthUnauthenticated());
    whenListen(
      cubit,
      const Stream<AuthState>.empty(),
      initialState: const AuthUnauthenticated(),
    );

    await tester.pumpWidget(_harness(cubit));

    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('routes a client session to the client shell', (tester) async {
    final driversCubit = MockDriversCubit();
    final profileSummaryCubit = MockProfileSummaryCubit();
    whenListen(
      driversCubit,
      const Stream<DriversState>.empty(),
      initialState: const DriversState(
        status: DriversStatus.loaded,
        drivers: testRecentDrivers,
      ),
    );
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    when(() => driversCubit.loadRecentDrivers()).thenAnswer((_) async {});
    final dependentsCubit = MockDependentsCubit();
    whenListen(
      dependentsCubit,
      const Stream<DependentsState>.empty(),
      initialState: const DependentsState(),
    );
    final searchCubit = MockDriverSearchCubit();
    whenListen(
      searchCubit,
      const Stream<DriverSearchState>.empty(),
      initialState: const DriverSearchState(),
    );
    when(searchCubit.loadRecommended).thenAnswer((_) async {});
    final clientHomeCubit = MockClientHomeCubit();
    whenListen(
      clientHomeCubit,
      const Stream<ClientHomeState>.empty(),
      initialState: ClientHomeState(
        status: ClientHomeStatus.ready,
        home: testClientHome(),
      ),
    );
    when(clientHomeCubit.loadHome).thenAnswer((_) async {});
    final clientVansCubit = MockClientVansCubit();
    whenListen(
      clientVansCubit,
      const Stream<ClientVansState>.empty(),
      initialState: const ClientVansState(),
    );
    when(clientVansCubit.loadVans).thenAnswer((_) async {});
    final autocompleteDatasource = MockPlaceAutocompleteDataSource();
    when(() => autocompleteDatasource.findSuggestions(any(), any()))
        .thenAnswer((_) async => const Ok([]));
    getIt
      ..registerFactory<ClientHomeCubit>(() => clientHomeCubit)
      ..registerFactory<ClientVansCubit>(() => clientVansCubit)
      ..registerFactory<DriversCubit>(() => driversCubit)
      ..registerFactory<ProfileSummaryCubit>(() => profileSummaryCubit)
      ..registerFactory<DriverSearchCubit>(() => searchCubit)
      ..registerFactory<DependentsCubit>(() => dependentsCubit)
      ..registerFactory<ConversationsInboxCubit>(
        () => readyConversationsCubit(),
      )
      ..registerFactory<PlaceAutocompleteController>(
        () => PlaceAutocompleteController(datasource: autocompleteDatasource),
      );
    registerVanCentralCubit();

    final state = AuthAuthenticated(
      FakeAuthSession(profile: const FakeUserProfile(type: UserType.client)),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<AuthState>.empty(), initialState: state);

    await tester.pumpWidget(_harness(cubit));

    expect(find.byType(ClientShell), findsOneWidget);
    expect(find.byType(DriverShell), findsNothing);
    expect(find.text('Nenhuma van vinculada'), findsOneWidget);

    clearInteractions(clientHomeCubit);
    clearInteractions(clientVansCubit);
    changes.add(null);
    await tester.pump();
    verify(clientHomeCubit.loadHome).called(1);
    verify(clientVansCubit.loadVans).called(1);
  });

  testWidgets('routes a driver session to the driver shell', (tester) async {
    final profileSummaryCubit = MockProfileSummaryCubit();
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    final autocompleteDatasource = MockPlaceAutocompleteDataSource();
    when(() => autocompleteDatasource.findSuggestions(any(), any()))
        .thenAnswer((_) async => const Ok([]));
    getIt
      ..registerFactory<DriverHomeCubit>(DriverHomeCubit.new)
      ..registerFactory<ProfileSummaryCubit>(() => profileSummaryCubit)
      ..registerFactory<ConversationsInboxCubit>(
        () => readyConversationsCubit(),
      )
      ..registerFactory<DriverNegotiationsCubit>(readyNegotiationsCubit)
      ..registerFactory<PlaceAutocompleteController>(
        () => PlaceAutocompleteController(datasource: autocompleteDatasource),
      );
    registerVanCentralCubit();

    final state = AuthAuthenticated(
      FakeAuthSession(profile: const FakeUserProfile(type: UserType.driver)),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<AuthState>.empty(), initialState: state);

    await tester.pumpWidget(_harness(cubit));

    expect(find.byType(DriverShell), findsOneWidget);
    expect(find.byType(ClientShell), findsNothing);
  });

  testWidgets('routes an assistant session to the assistant shell', (
    tester,
  ) async {
    final assistantCubit = MockAssistantVanSelectorCubit();
    whenListen(
      assistantCubit,
      const Stream<AssistantVanSelectorState>.empty(),
      initialState: const AssistantVanSelectorState(),
    );
    when(() => assistantCubit.loadVans()).thenAnswer((_) async {});
    final profileSummaryCubit = MockProfileSummaryCubit();
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    getIt
      ..registerFactory<AssistantVanSelectorCubit>(() => assistantCubit)
      ..registerFactory<ProfileSummaryCubit>(() => profileSummaryCubit);
    registerFakeAssistantTabs(getIt);

    final state = AuthAuthenticated(
      FakeAuthSession(profile: const FakeUserProfile(type: UserType.assistant)),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<AuthState>.empty(), initialState: state);

    await tester.pumpWidget(_harness(cubit));

    expect(find.byType(AssistantShell), findsOneWidget);
    expect(find.byType(DriverShell), findsNothing);
    expect(find.byType(ClientShell), findsNothing);
    verify(() => assistantCubit.loadVans()).called(1);
    final context = tester.element(find.byType(AssistantShell));
    final navigation = openDriverVans(context);
    await tester.pumpAndSettle();
    await navigation;
    expect(tester.takeException(), isNull);
    expect(find.byType(AssistantShell), findsOneWidget);
    expect(find.text('Acesso não autorizado.'), findsOneWidget);
  });

  testWidgets('starting a session closes the pages pushed over the login', (
    tester,
  ) async {
    final loginCubit = MockLoginCubit();
    whenListen(
      loginCubit,
      const Stream<LoginState>.empty(),
      initialState: const LoginState(),
    );
    final profileSummaryCubit = MockProfileSummaryCubit();
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    getIt
      ..registerFactoryParam<LoginCubit, StartSession, void>(
        (_, _) => loginCubit,
      )
      ..registerFactory<DriverHomeCubit>(DriverHomeCubit.new)
      ..registerFactory<ProfileSummaryCubit>(() => profileSummaryCubit)
      ..registerFactory<ConversationsInboxCubit>(
        () => readyConversationsCubit(),
      )
      ..registerFactory<DriverNegotiationsCubit>(readyNegotiationsCubit);
    registerVanCentralCubit();
    final authenticated = AuthAuthenticated(
      FakeAuthSession(profile: const FakeUserProfile(type: UserType.driver)),
    );
    final states = StreamController<AuthState>();
    addTearDown(states.close);
    when(() => cubit.state).thenReturn(const AuthUnauthenticated());
    whenListen(cubit, states.stream, initialState: const AuthUnauthenticated());

    await tester.pumpWidget(_harness(cubit));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('código')),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('código'), findsOneWidget);

    when(() => cubit.state).thenReturn(authenticated);
    states.add(authenticated);
    await tester.pumpAndSettle();

    expect(find.text('código'), findsNothing);
    expect(find.byType(DriverShell), findsOneWidget);
  });

  testWidgets('losing the session pops pushed routes and shows login', (
    tester,
  ) async {
    final loginCubit = MockLoginCubit();
    whenListen(
      loginCubit,
      const Stream<LoginState>.empty(),
      initialState: const LoginState(),
    );
    final profileSummaryCubit = MockProfileSummaryCubit();
    whenListen(
      profileSummaryCubit,
      const Stream<ProfileSummaryState>.empty(),
      initialState: const ProfileSummaryState(),
    );
    getIt
      ..registerFactoryParam<LoginCubit, StartSession, void>(
        (_, _) => loginCubit,
      )
      ..registerFactory<DriverHomeCubit>(DriverHomeCubit.new)
      ..registerFactory<ProfileSummaryCubit>(() => profileSummaryCubit)
      ..registerFactory<ConversationsInboxCubit>(
        () => readyConversationsCubit(),
      )
      ..registerFactory<DriverNegotiationsCubit>(readyNegotiationsCubit);
    registerVanCentralCubit();

    final authenticated = AuthAuthenticated(
      FakeAuthSession(profile: const FakeUserProfile(type: UserType.driver)),
    );
    final states = StreamController<AuthState>();
    addTearDown(states.close);
    when(() => cubit.state).thenReturn(authenticated);
    whenListen(cubit, states.stream, initialState: authenticated);

    await tester.pumpWidget(_harness(cubit));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('detalhes')),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('detalhes'), findsOneWidget);

    when(() => cubit.state).thenReturn(const AuthUnauthenticated());
    states.add(const AuthUnauthenticated());
    await tester.pumpAndSettle();

    expect(find.text('detalhes'), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
