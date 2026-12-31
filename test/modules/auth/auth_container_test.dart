import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/auth_container.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/auth_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/auth_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/request_signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/resend_email_verification_code.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_password.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_up.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/verify_email_code.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';

import 'account_fixtures.dart';
import 'auth_mocks.dart';
import 'data/auth_data_mocks.dart';
import 'presentation/auth_presentation_mocks.dart';

void main() {
  late GetIt getIt;
  late MockAuthLocalDataSource local;
  late MockAuthRepository repository;

  setUp(() {
    getIt = GetIt.asNewInstance();
    local = MockAuthLocalDataSource();
    repository = MockAuthRepository();
    getIt
      ..registerSingleton<AuthLocalDataSource>(local)
      ..registerSingleton<AuthRepository>(repository);
  });

  group('buildSessionAccessTokenSource', () {
    test('readAccessToken returns stored token when unexpired', () async {
      final valid = testAuthSessionDto(
        expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      );
      when(local.readSession).thenAnswer((_) async => valid);

      final source = buildSessionAccessTokenSource(getIt);

      expect(await source.readAccessToken(), 'access-1');
      verifyNever(repository.refreshSession);
    });

    test(
      'readAccessToken proactively refreshes when stored token is expired',
      () async {
        final expired = testAuthSessionDto(
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );
        final refreshed = testAuthSessionDto(
          expiresAt: DateTime.now().add(const Duration(minutes: 15)),
        ).copyWith(accessToken: 'access-2');
        when(local.readSession).thenAnswer((_) async => expired);
        when(repository.refreshSession).thenAnswer(
          (_) async => Ok<AuthFailure, AuthSession?>(refreshed),
        );

        final source = buildSessionAccessTokenSource(getIt);

        expect(await source.readAccessToken(), 'access-2');
        verify(repository.refreshSession).called(1);
      },
    );

    test('refreshAccessToken returns the rotated token', () async {
      final previous = testAuthSessionDto(
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      final refreshed = testAuthSessionDto(
        expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      ).copyWith(accessToken: 'access-2');
      when(local.readSession).thenAnswer((_) async => previous);
      when(repository.refreshSession).thenAnswer(
        (_) async => Ok<AuthFailure, AuthSession?>(refreshed),
      );

      final source = buildSessionAccessTokenSource(getIt);

      expect(await source.refreshAccessToken(), 'access-2');
    });

    test(
      'refreshAccessToken returns null when refresh keeps the same expired token',
      () async {
        final expired = testAuthSessionDto(
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );
        when(local.readSession).thenAnswer((_) async => expired);
        when(repository.refreshSession).thenAnswer(
          (_) async => Ok<AuthFailure, AuthSession?>(expired),
        );

        final source = buildSessionAccessTokenSource(getIt);

        expect(await source.refreshAccessToken(), isNull);
      },
    );
  });

  group('buildEmailCodeVerificationCubit', () {
    late MockVerifyEmailCode verifyEmailCode;
    late MockResendEmailVerificationCode resendCode;
    late MockSignUp signUp;
    late MockRequestSignupCode requestSignupCode;

    setUpAll(registerAuthFallbacks);

    setUp(() {
      verifyEmailCode = MockVerifyEmailCode();
      resendCode = MockResendEmailVerificationCode();
      signUp = MockSignUp();
      requestSignupCode = MockRequestSignupCode();
      when(
        () => verifyEmailCode(
          email: any(named: 'email'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) async => const Err(InvalidCodeAccountFailure()));
      when(
        () => signUp(any(), code: any(named: 'code')),
      ).thenAnswer((_) async => const Err(InvalidCodeAccountFailure()));
      when(() => resendCode(any())).thenAnswer((_) async => const Ok(null));
      when(
        () => requestSignupCode(any(), previous: any(named: 'previous')),
      ).thenAnswer((_) async => Ok(sentSignupCode));
      getIt
        ..registerSingleton<VerifyEmailCode>(verifyEmailCode)
        ..registerSingleton<ResendEmailVerificationCode>(resendCode)
        ..registerSingleton<SignUp>(signUp)
        ..registerSingleton<RequestSignupCode>(requestSignupCode)
        ..registerSingleton<SignInWithPassword>(MockSignInWithPassword());
    });

    test('a sign-up creates the account and sends codes for it', () async {
      final cubit = buildEmailCodeVerificationCubit(
        getIt,
        EmailCodeVerificationRequest.ofSignup(
          PendingSignup(form: validClientSignupForm, code: sentSignupCode),
        ),
        (_) {},
      );
      addTearDown(cubit.close);

      cubit.updateCode('123456');
      await pumpEventQueue();
      await cubit.resend();

      verify(() => signUp(validClientSignupForm, code: '123456')).called(1);
      verify(
        () => requestSignupCode(
          validClientSignupForm,
          previous: sentSignupCode,
        ),
      ).called(1);
    });

    test('an existing account verifies its e-mail', () async {
      final cubit = buildEmailCodeVerificationCubit(
        getIt,
        const EmailCodeVerificationRequest(
          email: 'ana@vanep.com.br',
          password: 'Secret@1',
          codeAlreadySent: false,
        ),
        (_) {},
      );
      addTearDown(cubit.close);

      cubit.updateCode('123456');
      await pumpEventQueue();
      await cubit.resend();

      verify(
        () => verifyEmailCode(email: 'ana@vanep.com.br', code: '123456'),
      ).called(1);
      verify(() => resendCode('ana@vanep.com.br')).called(1);
      expect(cubit.state.feedback, const CodeResentFeedback());
    });
  });
}
