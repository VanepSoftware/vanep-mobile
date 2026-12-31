import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/code_resend_cooldown.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';

import '../account_fixtures.dart';
import '../auth_fixtures.dart';
import 'auth_presentation_mocks.dart';

void main() {
  late MockVerifyEmailCode verifyEmailCode;
  late MockResendEmailVerificationCode resendCode;
  late MockSignInWithPassword signInWithPassword;
  late List<AuthSession> startedSessions;
  late List<SignupCode?> previousCodes;
  SignupCode? nextSignupCode;

  final session = FakeAuthSession();
  const initial = EmailCodeVerificationState(
    email: 'ana@vanep.com.br',
    password: 'secret1',
  );
  final typed = initial.copyWith(code: '123456');

  setUp(() {
    verifyEmailCode = MockVerifyEmailCode();
    resendCode = MockResendEmailVerificationCode();
    signInWithPassword = MockSignInWithPassword();
    startedSessions = [];
    previousCodes = [];
    nextSignupCode = null;
  });

  EmailCodeVerificationCubit buildCubit({SignupCode? signupCode}) =>
      EmailCodeVerificationCubit(
        confirmCode: (code) =>
            verifyEmailCode(email: 'ana@vanep.com.br', code: code),
        sendCode: (previous) async {
          previousCodes.add(previous);
          final result = await resendCode('ana@vanep.com.br');
          return result.fold(Err.new, (_) => Ok(nextSignupCode));
        },
        signInWithPassword: signInWithPassword,
        startSession: startedSessions.add,
        cooldown: CodeResendCooldown(seconds: 30),
        email: 'ana@vanep.com.br',
        password: 'secret1',
        codeAlreadySent: true,
        signupCode: signupCode,
      );

  void stubVerify(Result<AccountFailure, void> result) {
    when(
      () => verifyEmailCode(
        email: any(named: 'email'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => result);
  }

  void stubSignIn(Result<AuthFailure, AuthSession> result) {
    when(
      () => signInWithPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => result);
  }

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'updateCode keeps at most six digits and auto-verifies at six',
    setUp: () {
      stubVerify(const Ok(null));
      stubSignIn(Ok(session));
    },
    build: buildCubit,
    act: (cubit) => cubit.updateCode('12a3-45678'),
    expect: () => [
      initial.copyWith(code: '123456'),
      initial.copyWith(
        code: '123456',
        status: EmailCodeVerificationStatus.verifying,
      ),
      initial.copyWith(
        code: '123456',
        status: EmailCodeVerificationStatus.signedIn,
      ),
    ],
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'a correct code signs in with the password kept in memory',
    setUp: () {
      stubVerify(const Ok(null));
      stubSignIn(Ok(session));
    },
    build: buildCubit,
    seed: () => typed,
    act: (cubit) => cubit.verify(),
    expect: () => [
      typed.copyWith(status: EmailCodeVerificationStatus.verifying),
      typed.copyWith(status: EmailCodeVerificationStatus.signedIn),
    ],
    verify: (_) {
      expect(startedSessions, [session]);
      verify(
        () =>
            signInWithPassword(email: 'ana@vanep.com.br', password: 'secret1'),
      ).called(1);
    },
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'a verified e-mail whose sign-in fails sends the user back to login',
    setUp: () {
      stubVerify(const Ok(null));
      stubSignIn(const Err(NetworkAuthFailure()));
    },
    build: buildCubit,
    seed: () => typed,
    act: (cubit) => cubit.verify(),
    expect: () => [
      typed.copyWith(status: EmailCodeVerificationStatus.verifying),
      typed.copyWith(status: EmailCodeVerificationStatus.verified),
    ],
    verify: (_) => expect(startedSessions, isEmpty),
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'an invalid code becomes feedback and keeps the code editable',
    setUp: () => stubVerify(const Err(InvalidCodeAccountFailure())),
    build: buildCubit,
    seed: () => typed,
    act: (cubit) => cubit.verify(),
    expect: () => [
      typed.copyWith(status: EmailCodeVerificationStatus.verifying),
      typed.copyWith(
        feedback: const AccountFailureCodeFeedback(InvalidCodeAccountFailure()),
      ),
    ],
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'verify waits for six digits',
    build: buildCubit,
    seed: () => initial.copyWith(code: '123'),
    act: (cubit) => cubit.verify(),
    expect: () => <EmailCodeVerificationState>[],
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'resend sends a new code and starts the cooldown',
    setUp: () =>
        when(() => resendCode(any()))
            .thenAnswer((_) async => const Ok<AccountFailure, void>(null)),
    build: buildCubit,
    seed: () => initial.copyWith(code: '12'),
    act: (cubit) => cubit.resend(),
    expect: () => [
      initial.copyWith(
        code: '12',
        status: EmailCodeVerificationStatus.resending,
      ),
      initial.copyWith(feedback: const CodeResentFeedback()),
      initial.copyWith(
        feedback: const CodeResentFeedback(),
        resendSecondsLeft: 30,
      ),
    ],
    verify: (_) => verify(() => resendCode('ana@vanep.com.br')).called(1),
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'resend is blocked during the cooldown',
    build: buildCubit,
    seed: () => initial.copyWith(resendSecondsLeft: 12),
    act: (cubit) => cubit.resend(),
    expect: () => <EmailCodeVerificationState>[],
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'startResendCooldown publishes the remaining seconds',
    build: buildCubit,
    act: (cubit) => cubit.startResendCooldown(),
    expect: () => [initial.copyWith(resendSecondsLeft: 30)],
  );

  blocTest<EmailCodeVerificationCubit, EmailCodeVerificationState>(
    'clearFeedback removes the shown feedback',
    build: buildCubit,
    seed: () => initial.copyWith(feedback: const CodeResentFeedback()),
    act: (cubit) => cubit.clearFeedback(),
    expect: () => [initial],
  );

  group('sign-up without an account', () {
    SignupCode codeUntil(Duration wait, {bool isLimited = false}) => SignupCode(
      email: 'ana@vanep.com.br',
      expiresAt: signupNow.add(const Duration(minutes: 30)),
      resendAt: DateTime.now().add(wait),
      isLimited: isLimited,
    );

    test('taken data leaves the code screen', () async {
      const failure = AccountValidationFailure({
        AccountField.document: AccountFieldIssue.duplicate,
      });
      stubVerify(const Err(failure));
      final cubit = buildCubit(signupCode: sentSignupCode)
        ..updateCode('123456');
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, EmailCodeVerificationStatus.rejected);
      expect(cubit.state.feedback, const AccountFailureCodeFeedback(failure));
    });

    test('a refusal of the code itself stays on the screen', () async {
      stubVerify(
        const Err(
          AccountValidationFailure({
            AccountField.code: AccountFieldIssue.rejected,
          }),
        ),
      );
      final cubit = buildCubit(signupCode: sentSignupCode)
        ..updateCode('123456');
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, EmailCodeVerificationStatus.editing);
    });

    test('counts until the time of the code', () async {
      final cubit = buildCubit(
        signupCode: codeUntil(const Duration(seconds: 12)),
      )..startResendCooldown();
      addTearDown(cubit.close);

      expect(cubit.state.resendSecondsLeft, 12);
      expect(cubit.state.isLimited, isFalse);
    });

    test('the daily limit holds the resend and announces nothing', () async {
      when(() => resendCode(any()))
          .thenAnswer((_) async => const Ok<AccountFailure, void>(null));
      final first = codeUntil(Duration.zero);
      nextSignupCode = codeUntil(const Duration(hours: 5), isLimited: true);
      final cubit = buildCubit(signupCode: first);
      addTearDown(cubit.close);
      cubit.updateCode('12');

      await cubit.resend();

      expect(previousCodes, [first]);
      expect(cubit.state.isLimited, isTrue);
      expect(cubit.state.canResend, isFalse);
      expect(cubit.state.feedback, isNull);
      expect(cubit.state.code, '12');
      expect(cubit.state.signupCode, nextSignupCode);
    });
  });

  group('leaving the screen while a request is in flight', () {
    late Completer<Result<AccountFailure, void>> verifyAnswer;
    late Completer<Result<AuthFailure, AuthSession>> signInAnswer;
    late Completer<Result<AccountFailure, void>> resendAnswer;

    setUp(() {
      verifyAnswer = Completer();
      signInAnswer = Completer();
      resendAnswer = Completer();
      when(
        () => verifyEmailCode(
          email: any(named: 'email'),
          code: any(named: 'code'),
        ),
      ).thenAnswer((_) => verifyAnswer.future);
      when(
        () => signInWithPassword(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => signInAnswer.future);
      when(() => resendCode(any())).thenAnswer((_) => resendAnswer.future);
    });

    EmailCodeVerificationCubit typedCubit() =>
        buildCubit()..updateCode('123456');

    test('a rejected code that arrives after leaving is ignored', () async {
      final cubit = typedCubit();

      await cubit.close();
      verifyAnswer.complete(const Err(InvalidCodeAccountFailure()));
      await Future<void>.delayed(Duration.zero);
    });

    test(
      'a verified code that arrives after leaving does not sign in',
      () async {
        final cubit = typedCubit();

        await cubit.close();
        verifyAnswer.complete(const Ok(null));
        await Future<void>.delayed(Duration.zero);

        verifyNever(
          () => signInWithPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );
        expect(startedSessions, isEmpty);
      },
    );

    test(
      'a sign-in that ends after leaving still starts the session',
      () async {
        final cubit = typedCubit();

        verifyAnswer.complete(const Ok(null));
        await Future<void>.delayed(Duration.zero);
        await cubit.close();
        signInAnswer.complete(Ok(session));
        await Future<void>.delayed(Duration.zero);

        expect(startedSessions, [session]);
      },
    );

    test('a failed sign-in that ends after leaving is ignored', () async {
      final cubit = typedCubit();

      verifyAnswer.complete(const Ok(null));
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      signInAnswer.complete(const Err(NetworkAuthFailure()));
      await Future<void>.delayed(Duration.zero);

      expect(startedSessions, isEmpty);
    });

    test('a resend that ends after leaving is ignored', () async {
      final cubit = buildCubit();

      final pending = cubit.resend();
      await cubit.close();
      resendAnswer.complete(const Ok(null));

      await expectLater(pending, completes);
    });
  });
}
