import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/account_type_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/email_code_verification_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/password_reset_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/login_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/signup_page.dart';

import '../account_fixtures.dart';
import 'auth_presentation_mocks.dart';

Widget loginHarness(LoginCubit cubit, {AuthCubit? authCubit}) {
  return BlocProvider<AuthCubit>.value(
    value: authCubit ?? MockAuthCubit(),
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: BlocProvider<LoginCubit>.value(
        value: cubit,
        child: const LoginPage(),
      ),
    ),
  );
}

void main() {
  late MockLoginCubit cubit;

  const filled = LoginState(email: 'ana@vanep.com.br', password: 'secret1');

  setUp(() {
    cubit = MockLoginCubit();
    when(() => cubit.clearFailure()).thenReturn(null);
  });

  void givenState(LoginState state, {Stream<LoginState>? changes}) {
    when(() => cubit.state).thenReturn(state);
    whenListen(
      cubit,
      changes ?? const Stream<LoginState>.empty(),
      initialState: state,
    );
  }

  testWidgets('typing forwards e-mail and password to the cubit', (
    tester,
  ) async {
    givenState(const LoginState());
    when(() => cubit.updateEmail(any())).thenReturn(null);
    when(() => cubit.updatePassword(any())).thenReturn(null);

    await tester.pumpWidget(loginHarness(cubit));
    await tester.enterText(find.byType(TextField).at(0), 'ana@vanep.com.br');
    await tester.enterText(find.byType(TextField).at(1), 'secret1');

    verify(() => cubit.updateEmail('ana@vanep.com.br')).called(1);
    verify(() => cubit.updatePassword('secret1')).called(1);
  });

  testWidgets('the sign-in button is disabled until the form is filled', (
    tester,
  ) async {
    givenState(const LoginState());

    await tester.pumpWidget(loginHarness(cubit));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('tapping Entrar submits the password', (tester) async {
    givenState(filled);
    when(() => cubit.submitPassword()).thenAnswer((_) async {});

    await tester.pumpWidget(loginHarness(cubit));
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();

    verify(() => cubit.submitPassword()).called(1);
  });

  final inlineMessages = <AuthFailure, String>{
    const InvalidCredentialsAuthFailure(): 'E-mail ou senha incorretos.',
    const AccountLockedAuthFailure():
        'Muitas tentativas sem sucesso. Tente de novo em alguns minutos.',
    const TooManyRequestsAuthFailure():
        'Muitas requisições. Aguarde um instante e tente de novo.',
  };

  for (final entry in inlineMessages.entries) {
    testWidgets('shows inline message for ${entry.key.runtimeType}', (
      tester,
    ) async {
      givenState(filled.copyWith(failure: entry.key));

      await tester.pumpWidget(loginHarness(cubit));
      await tester.pump();

      expect(find.text(entry.value), findsOneWidget);
      verifyNever(() => cubit.clearFailure());
    });
  }

  testWidgets('shows feedback message for NetworkAuthFailure', (tester) async {
    givenState(
      filled,
      changes: Stream.value(
        filled.copyWith(failure: const NetworkAuthFailure()),
      ),
    );

    await tester.pumpWidget(loginHarness(cubit));
    await tester.pump();

    expect(
      find.text('Não foi possível entrar. Tente novamente.'),
      findsOneWidget,
    );
    verify(() => cubit.clearFailure()).called(1);
  });

  testWidgets('Criar conta opens the account type choice', (tester) async {
    givenState(const LoginState());

    await tester.pumpWidget(loginHarness(cubit));
    await tester.scrollUntilVisible(
      find.text('Criar conta'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountTypePage), findsOneWidget);
  });

  testWidgets('an unverified account opens code verification', (tester) async {
    final verificationCubit = MockEmailCodeVerificationCubit();
    const verificationState = EmailCodeVerificationState(
      email: 'ana@vanep.com.br',
      password: 'secret1',
    );
    whenListen(
      verificationCubit,
      const Stream<EmailCodeVerificationState>.empty(),
      initialState: verificationState,
    );
    final requests = <EmailCodeVerificationRequest>[];
    getIt.registerFactoryParam<
      EmailCodeVerificationCubit,
      EmailCodeVerificationRequest,
      StartSession
    >((request, _) {
      requests.add(request);
      return verificationCubit;
    });
    addTearDown(getIt.reset);
    final authCubit = MockAuthCubit();
    whenListen(
      authCubit,
      const Stream<AuthState>.empty(),
      initialState: const AuthUnauthenticated(),
    );
    givenState(
      filled,
      changes: Stream.value(
        filled.copyWith(failure: const EmailNotVerifiedAuthFailure()),
      ),
    );

    await tester.pumpWidget(loginHarness(cubit, authCubit: authCubit));
    await tester.pumpAndSettle();

    expect(find.byType(EmailCodeVerificationPage), findsOneWidget);
    expect(requests, [
      const EmailCodeVerificationRequest(
        email: 'ana@vanep.com.br',
        password: 'secret1',
        codeAlreadySent: false,
      ),
    ]);
    verifyNever(() => verificationCubit.startResendCooldown());
  });

  testWidgets('the Google button starts Google sign-in', (tester) async {
    givenState(const LoginState());
    when(() => cubit.signInWithGoogle()).thenAnswer((_) async {});

    await tester.pumpWidget(loginHarness(cubit));
    await tester.ensureVisible(find.text('Entrar com Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar com Google'));

    verify(() => cubit.signInWithGoogle()).called(1);
  });

  testWidgets('a new Google user continues to the account type choice', (
    tester,
  ) async {
    givenState(
      const LoginState(),
      changes: Stream.value(
        const LoginState(
          failure: RegistrationRequiredAuthFailure(googleTicket),
        ),
      ),
    );

    await tester.pumpWidget(loginHarness(cubit));
    await tester.pumpAndSettle();

    expect(find.byType(AccountTypePage), findsOneWidget);
  });

  testWidgets('Esqueci minha senha opens the reset with the typed e-mail', (
    tester,
  ) async {
    final resetCubit = MockPasswordResetCubit();
    whenListen(
      resetCubit,
      const Stream<PasswordResetState>.empty(),
      initialState: const PasswordResetState(email: 'ana@vanep.com.br'),
    );
    final initialEmails = <String>[];
    getIt.registerFactoryParam<PasswordResetCubit, String, void>((email, _) {
      initialEmails.add(email);
      return resetCubit;
    });
    addTearDown(getIt.reset);
    givenState(filled);

    await tester.pumpWidget(loginHarness(cubit));
    await tester.ensureVisible(find.text('Esqueci minha senha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Esqueci minha senha'));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordResetPage), findsOneWidget);
    expect(initialEmails, ['ana@vanep.com.br']);

    tester.state<NavigatorState>(find.byType(Navigator)).pop(true);
    await tester.pumpAndSettle();

    expect(find.byType(PasswordResetPage), findsNothing);
    expect(
      find.text('Senha redefinida! Entre com a nova senha.'),
      findsOneWidget,
    );
  });

  testWidgets('an assistant signs up with the same form as everyone else', (
    tester,
  ) async {
    final entries = <SignupEntry>[];
    getIt.registerFactoryParam<SignupCubit, SignupEntry, StartSession>((
      entry,
      _,
    ) {
      entries.add(entry);
      final signupCubit = MockSignupCubit();
      whenListen(
        signupCubit,
        const Stream<SignupState>.empty(),
        initialState: SignupState(form: SignupForm(type: entry.type)),
      );
      return signupCubit;
    });
    addTearDown(getIt.reset);
    givenState(const LoginState());

    await tester.pumpWidget(loginHarness(cubit));
    await tester.ensureVisible(find.text('Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sou assistente'));
    await tester.pumpAndSettle();

    expect(find.byType(SignupPage), findsOneWidget);
    expect(find.text('Cadastro de assistente'), findsOneWidget);
    expect(entries.single.type, UserType.assistant);
  });
}
