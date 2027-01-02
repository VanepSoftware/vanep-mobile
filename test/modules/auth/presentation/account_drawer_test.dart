import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/profile_edit_failure.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/onboarding_step.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/personal_data_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/personal_data_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/account_drawer.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/profile_header.dart';

import '../../ibge_locations/ibge_locations_mocks.dart';
import '../auth_fixtures.dart';
import '../auth_mocks.dart';
import 'auth_presentation_mocks.dart';

class ClientProfile implements UserProfile {
  const ClientProfile();

  @override
  List<OnboardingStep> get pendingOnboardingSteps => const [];

  @override
  String get token => 'client-token';

  @override
  String? get name => 'Alex Morgan';

  @override
  String? get email => 'alex.morgan@example.com';

  @override
  String? get phone => '11988887777';

  @override
  String? get document => '12345678901';

  @override
  String? get birthDate => '1990-05-15';

  @override
  Gender? get gender => Gender.male;

  @override
  UserType? get type => UserType.client;

  @override
  String? get pendingEmail => null;

  @override
  DateTime? get nameChangeAvailableAt => null;

  @override
  DateTime? get phoneChangeAvailableAt => null;

  @override
  DateTime? get emailChangeAvailableAt => null;
}

Widget drawerHarness(
  AuthCubit cubit,
  UserProfile profile, {
  String? photoUrl,
  double? rating,
  String? city,
  String? statusLabel,
  Color? statusColor,
  bool isSummaryLoading = false,
  Future<void> Function(BuildContext context)? openSettings,
  Future<void> Function(BuildContext context)? openProfessionalData,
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
    home: BlocProvider<AuthCubit>.value(
      value: cubit,
      child: Scaffold(
        body: AccountDrawer(
          profile: profile,
          photoUrl: photoUrl,
          rating: rating,
          city: city,
          statusLabel: statusLabel,
          statusColor: statusColor,
          isSummaryLoading: isSummaryLoading,
          openSettings: openSettings,
          openProfessionalData: openProfessionalData,
        ),
      ),
    ),
  );
}

void main() {
  late MockAuthCubit cubit;

  setUp(() => cubit = MockAuthCubit());

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('shows the profile header and account entries for a client', (
    tester,
  ) async {
    await tester.pumpWidget(drawerHarness(cubit, const ClientProfile()));

    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('alex.morgan@example.com'), findsOneWidget);
    expect(find.text('Conta'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Endereços'), findsNothing);
    expect(find.text('Formas de pagamento'), findsOneWidget);
    expect(find.byType(VanepAvatar), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsNothing);
    expect(find.text('Serviços'), findsNothing);
    expect(find.text('Gerenciar dependentes'), findsNothing);
    expect(find.text('Contratos'), findsNothing);

    await tester.scrollUntilVisible(find.text('Preferências'), 200);
    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Privacidade e segurança'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sair'), 200);
    expect(find.text('Sair'), findsOneWidget);
  });

  testWidgets('shows professional data and no service entries for a driver', (
    tester,
  ) async {
    await tester.pumpWidget(drawerHarness(cubit, const FakeUserProfile()));

    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Dados profissionais'), findsOneWidget);
    expect(find.text('Onde você atende'), findsNothing);
    expect(find.text('Vans'), findsNothing);
    expect(find.text('Endereços'), findsNothing);
  });

  testWidgets('skeletons only the photo of a client while the summary loads', (
    tester,
  ) async {
    await tester.pumpWidget(
      drawerHarness(cubit, const ClientProfile(), isSummaryLoading: true),
    );

    expect(find.text('Alex Morgan'), findsOneWidget);
    expect(find.text('alex.morgan@example.com'), findsOneWidget);
    expect(find.byType(VanepSkeleton), findsOneWidget);
  });

  testWidgets('skeletons the summary fields while the summary loads', (
    tester,
  ) async {
    await tester.pumpWidget(
      drawerHarness(cubit, const FakeUserProfile(), isSummaryLoading: true),
    );

    // Name and e-mail come from the session, so they stay readable.
    expect(find.text('Ana Motorista'), findsOneWidget);
    expect(find.text('ana@vanep.com.br'), findsOneWidget);
    // Photo and rating come from the summary request, so they are shaded.
    expect(find.byType(VanepSkeleton), findsNWidgets(2));
    expect(find.byIcon(Icons.photo_camera_outlined), findsNothing);
  });

  testWidgets('drops the summary skeletons once the rating arrives', (
    tester,
  ) async {
    await tester.pumpWidget(
      drawerHarness(
        cubit,
        const FakeUserProfile(),
        rating: 4.8,
        isSummaryLoading: false,
      ),
    );

    expect(find.byType(VanepSkeleton), findsNothing);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.byType(VanepAvatar), findsOneWidget);
  });

  testWidgets('settings entry opens the settings page', (tester) async {
    var openedSettings = 0;
    await tester.pumpWidget(
      drawerHarness(
        cubit,
        const ClientProfile(),
        openSettings: (_) async => openedSettings++,
      ),
    );

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();

    expect(openedSettings, 1);
  });

  testWidgets('professional data opens the professional data screen', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      drawerHarness(
        cubit,
        const FakeUserProfile(),
        openProfessionalData: (_) async => opened++,
      ),
    );

    await tester.tap(find.text('Dados profissionais'));
    await tester.pumpAndSettle();

    expect(opened, 1);
  });

  testWidgets('disabled menu items do not navigate', (tester) async {
    await tester.pumpWidget(drawerHarness(cubit, const ClientProfile()));

    await tester.tap(find.text('Formas de pagamento'));
    await tester.pumpAndSettle();

    expect(find.byType(PersonalDataPage), findsNothing);
  });

  testWidgets('personal data opens editable page with account fields', (
    tester,
  ) async {
    registerAuthFallbacks();
    final refreshUserProfile = MockRefreshUserProfile();
    final patchUserProfile = MockPatchUserProfile();
    final requestEmailChange = MockRequestEmailChange();
    final findMyPersonalAddress = MockFindMyPersonalAddress();
    when(refreshUserProfile.call).thenAnswer(
      (_) async => const Ok<ProfileEditFailure, UserProfile>(ClientProfile()),
    );
    when(findMyPersonalAddress.call).thenAnswer(
      (_) async => const Ok<PersonalAddressFailure, PersonalAddress?>(null),
    );
    getIt.registerFactoryParam<PersonalDataCubit, SyncProfile, void>(
      (syncProfile, _) => PersonalDataCubit(
        refreshUserProfile: refreshUserProfile,
        patchUserProfile: patchUserProfile,
        requestEmailChange: requestEmailChange,
        findMyPersonalAddress: findMyPersonalAddress,
        upsertMyPersonalAddress: MockUpsertMyPersonalAddress(),
        deleteMyPersonalAddress: MockDeleteMyPersonalAddress(),
        lookupCep: MockLookupCep(),
        listStates: MockListStates(),
        listCities: MockListCities(),
        syncProfile: syncProfile,
      ),
    );
    when(() => cubit.syncProfile(any())).thenReturn(null);

    await tester.pumpWidget(drawerHarness(cubit, const ClientProfile()));

    await tester.tap(find.text('Dados pessoais'));
    await tester.pumpAndSettle();

    expect(find.byType(PersonalDataPage), findsOneWidget);
    expect(find.text('Nome'), findsOneWidget);
    expect(find.text('Alex Morgan'), findsWidgets);
    expect(find.text('Telefone'), findsOneWidget);
    expect(find.text('(11) 98888-7777'), findsOneWidget);
    expect(find.text('Documento'), findsOneWidget);
    expect(find.text('123.456.789-01'), findsOneWidget);
    expect(find.text('Data de nascimento'), findsOneWidget);
    expect(find.text('15/05/1990'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Gênero'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Gênero'), findsOneWidget);
    expect(find.text('Masculino'), findsOneWidget);
    expect(find.text('Salvar'), findsOneWidget);
  });

  testWidgets('sign out asks for confirmation before signing out', (
    tester,
  ) async {
    when(() => cubit.signOut()).thenAnswer((_) async {});

    await tester.pumpWidget(drawerHarness(cubit, const ClientProfile()));

    await tester.scrollUntilVisible(find.text('Sair'), 200);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sair'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();

    expect(find.text('Sair da conta?'), findsOneWidget);
    expect(
      find.text(
        'Sua sessão neste aparelho será encerrada. Você pode entrar de novo quando quiser.',
      ),
      findsOneWidget,
    );
    verifyNever(() => cubit.signOut());

    await tester.tap(find.widgetWithText(TextButton, 'Sair'));
    await tester.pumpAndSettle();

    verify(() => cubit.signOut()).called(1);
  });

  testWidgets('cancelling sign out keeps the session', (tester) async {
    when(() => cubit.signOut()).thenAnswer((_) async {});

    await tester.pumpWidget(drawerHarness(cubit, const FakeUserProfile()));

    await tester.scrollUntilVisible(find.text('Sair'), 200);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sair'));
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    verifyNever(() => cubit.signOut());
  });

  testWidgets('driver header shows rating and city under email', (
    tester,
  ) async {
    await tester.pumpWidget(
      drawerHarness(
        cubit,
        const FakeUserProfile(),
        rating: 4.8,
        city: 'São Paulo',
      ),
    );

    expect(find.text('Ana Motorista'), findsOneWidget);
    expect(find.text('ana@vanep.com.br'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text('São Paulo'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
  });

  testWidgets('assistant header shows status chip under email', (tester) async {
    await tester.pumpWidget(
      drawerHarness(
        cubit,
        const FakeUserProfile(
          name: 'Assistente',
          email: 'assistente@vanep.com.br',
          type: UserType.assistant,
        ),
        statusLabel: 'Convite pendente',
        statusColor: VanepColors.ratingStar,
      ),
    );

    expect(find.text('Assistente'), findsOneWidget);
    expect(find.text('assistente@vanep.com.br'), findsOneWidget);
    expect(find.byType(ProfileAssistantStatusChip), findsOneWidget);
    expect(find.text('Convite pendente'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);

    final label = tester.widget<Text>(find.text('Convite pendente'));
    expect(label.style?.color, VanepColors.ratingStar);
  });

  testWidgets('client header has no rating', (tester) async {
    await tester.pumpWidget(drawerHarness(cubit, const ClientProfile()));

    expect(find.text('alex.morgan@example.com'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsNothing);
  });

  testWidgets(
    'shows pending email confirmation hint on personal data menu item',
    (tester) async {
      await tester.pumpWidget(
        drawerHarness(
          cubit,
          const FakeUserProfile(pendingEmail: 'novo@vanep.com.br'),
        ),
      );

      expect(find.text('Confirme seu novo e-mail'), findsOneWidget);
    },
  );

  testWidgets(
    'does not show pending email confirmation hint without a pending email',
    (tester) async {
      await tester.pumpWidget(drawerHarness(cubit, const ClientProfile()));

      expect(find.text('Confirme seu novo e-mail'), findsNothing);
    },
  );
}
