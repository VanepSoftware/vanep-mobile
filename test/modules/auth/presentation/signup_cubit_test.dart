import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/google_signup_ticket.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_steps.dart';

import '../account_fixtures.dart';
import '../auth_fixtures.dart';
import '../auth_mocks.dart';
import 'auth_presentation_mocks.dart';

void main() {
  late MockRequestSignupCode requestSignupCode;
  late MockFindSignupDraft findSignupDraft;
  late MockSaveSignupDraft saveSignupDraft;
  late MockRemoveSignupDraft removeSignupDraft;
  late MockCheckSignupDuplicates checkSignupDuplicates;
  late MockCompleteGoogleSignup completeGoogleSignup;
  late MockSignInWithGoogle signInWithGoogle;
  late List<AuthSession> startedSessions;

  final filled = SignupState(form: validClientSignupForm);

  setUpAll(() {
    registerAuthFallbacks();
    registerFallbackValue(<AccountField>{});
  });

  setUp(() {
    requestSignupCode = MockRequestSignupCode();
    findSignupDraft = MockFindSignupDraft();
    saveSignupDraft = MockSaveSignupDraft();
    removeSignupDraft = MockRemoveSignupDraft();
    when(() => saveSignupDraft(any())).thenAnswer((_) async {});
    when(removeSignupDraft.call).thenAnswer((_) async {});
    checkSignupDuplicates = MockCheckSignupDuplicates();
    when(() => checkSignupDuplicates(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    completeGoogleSignup = MockCompleteGoogleSignup();
    signInWithGoogle = MockSignInWithGoogle();
    startedSessions = [];
  });

  SignupCubit buildCubit({GoogleSignupTicket? googleTicket}) => SignupCubit(
    requestSignupCode: requestSignupCode,
    findSignupDraft: findSignupDraft,
    saveSignupDraft: saveSignupDraft,
    removeSignupDraft: removeSignupDraft,
    clock: () => signupNow,
    checkSignupDuplicates: checkSignupDuplicates,
    completeGoogleSignup: completeGoogleSignup,
    signInWithGoogle: signInWithGoogle,
    startSession: startedSessions.add,
    entry: SignupEntry(type: UserType.client, googleTicket: googleTicket),
  );

  void stubCode(Result<AccountFailure, SignupCode> result) {
    when(() => requestSignupCode(any(), previous: any(named: 'previous')))
        .thenAnswer((_) async => result);
  }

  test('starts with an empty form of the chosen type', () {
    expect(
      buildCubit().state,
      const SignupState(form: SignupForm(type: UserType.client)),
    );
  });

  blocTest<SignupCubit, SignupState>(
    'editing a field updates the form and clears only that issue',
    build: buildCubit,
    seed: () => const SignupState(
      form: SignupForm(type: UserType.client),
      issues: {
        AccountField.name: AccountFieldIssue.required,
        AccountField.document: AccountFieldIssue.invalid,
      },
    ),
    act: (cubit) => cubit.updateName('Ana'),
    expect: () => [
      const SignupState(
        form: SignupForm(type: UserType.client, name: 'Ana'),
        issues: {AccountField.document: AccountFieldIssue.invalid},
      ),
    ],
  );

  blocTest<SignupCubit, SignupState>(
    'every field has its own update',
    build: buildCubit,
    act: (cubit) => cubit
      ..updateEmail('ana@vanep.com.br')
      ..updatePassword('Secret@1')
      ..updatePasswordConfirmation('Secret@1')
      ..updateDocument(validCpf)
      ..updatePhone('(11) 99999-0000')
      ..updateBirthDate(DateTime(1990, 5, 15))
      ..updateGender(Gender.female)
      ..updateAcceptTerms(true)
      ..updateDisplayName('Trans Vans')
      ..updateCnpj('11222333000181')
      ..updateExperienceYears('3'),
    verify: (cubit) => expect(
      cubit.state.form,
      SignupForm(
        type: UserType.client,
        email: 'ana@vanep.com.br',
        password: 'Secret@1',
        passwordConfirmation: 'Secret@1',
        document: validCpf,
        phone: '(11) 99999-0000',
        birthDate: DateTime(1990, 5, 15),
        gender: Gender.female,
        acceptTerms: true,
        displayName: 'Trans Vans',
        cnpj: '11222333000181',
        experienceYears: '3',
      ),
    ),
  );

  blocTest<SignupCubit, SignupState>(
    'submit asks for the code of the e-mail',
    setUp: () => stubCode(Ok(sentSignupCode)),
    build: buildCubit,
    seed: () => filled,
    act: (cubit) => cubit.submit(),
    expect: () => [
      filled.copyWith(status: SignupStatus.submitting),
      filled.copyWith(
        status: SignupStatus.awaitingCode,
        signupCode: sentSignupCode,
      ),
    ],
    verify: (_) =>
        verify(() => requestSignupCode(validClientSignupForm)).called(1),
  );

  blocTest<SignupCubit, SignupState>(
    'field issues from validation or duplicates go to the fields',
    setUp: () => stubCode(
      const Err(
        AccountValidationFailure({
          AccountField.email: AccountFieldIssue.duplicate,
        }),
      ),
    ),
    build: buildCubit,
    seed: () => filled,
    act: (cubit) => cubit.submit(),
    expect: () => [
      filled.copyWith(status: SignupStatus.submitting),
      filled.copyWith(
        issues: const {AccountField.email: AccountFieldIssue.duplicate},
        returnsToReview: true,
      ),
    ],
  );

  blocTest<SignupCubit, SignupState>(
    'failures without fields become feedback',
    setUp: () => stubCode(const Err(NetworkAccountFailure())),
    build: buildCubit,
    seed: () => filled,
    act: (cubit) => cubit.submit(),
    expect: () => [
      filled.copyWith(status: SignupStatus.submitting),
      filled.copyWith(failure: const NetworkAccountFailure()),
    ],
  );

  blocTest<SignupCubit, SignupState>(
    'a validation failure without known fields becomes feedback',
    setUp: () => stubCode(const Err(AccountValidationFailure({}))),
    build: buildCubit,
    seed: () => filled,
    act: (cubit) => cubit.submit(),
    expect: () => [
      filled.copyWith(status: SignupStatus.submitting),
      filled.copyWith(failure: const AccountValidationFailure({})),
    ],
  );

  blocTest<SignupCubit, SignupState>(
    'submit is ignored while a request is running',
    build: buildCubit,
    seed: () => filled.copyWith(status: SignupStatus.submitting),
    act: (cubit) => cubit.submit(),
    expect: () => <SignupState>[],
  );

  blocTest<SignupCubit, SignupState>(
    'clearFailure removes the shown failure',
    build: buildCubit,
    seed: () => filled.copyWith(failure: const NetworkAccountFailure()),
    act: (cubit) => cubit.clearFailure(),
    expect: () => [filled],
  );

  group('Google sign-up', () {
    final googleFilled = SignupState(
      form: validClientSignupForm,
      googleTicket: googleTicket,
    );
    final session = FakeAuthSession();

    void stubCompletion(Result<AccountFailure, void> result) {
      when(
        () => completeGoogleSignup(
          ticket: any(named: 'ticket'),
          form: any(named: 'form'),
        ),
      ).thenAnswer((_) async => result);
    }

    blocTest<SignupCubit, SignupState>(
      'completes with the ticket and repeats the Google grant',
      setUp: () {
        stubCompletion(const Ok(null));
        when(signInWithGoogle.call)
            .thenAnswer((_) async => Ok<AuthFailure, AuthSession>(session));
      },
      build: () => buildCubit(googleTicket: googleTicket),
      seed: () => googleFilled,
      act: (cubit) => cubit.submit(),
      expect: () => [
        googleFilled.copyWith(status: SignupStatus.submitting),
        googleFilled.copyWith(status: SignupStatus.signedIn),
      ],
      verify: (_) {
        verify(
          () => completeGoogleSignup(
            ticket: 'ticket-1',
            form: validClientSignupForm,
          ),
        ).called(1);
        verifyNever(
          () => requestSignupCode(any(), previous: any(named: 'previous')),
        );
        expect(startedSessions, [session]);
      },
    );

    blocTest<SignupCubit, SignupState>(
      'a completed account whose grant fails goes back to login',
      setUp: () {
        stubCompletion(const Ok(null));
        when(signInWithGoogle.call).thenAnswer(
          (_) async =>
              const Err<AuthFailure, AuthSession>(CancelledAuthFailure()),
        );
      },
      build: () => buildCubit(googleTicket: googleTicket),
      seed: () => googleFilled,
      act: (cubit) => cubit.submit(),
      expect: () => [
        googleFilled.copyWith(status: SignupStatus.submitting),
        googleFilled.copyWith(status: SignupStatus.registeredWithoutSession),
      ],
    );

    blocTest<SignupCubit, SignupState>(
      'an expired ticket becomes feedback',
      setUp: () =>
          stubCompletion(const Err(InvalidSignupTicketAccountFailure())),
      build: () => buildCubit(googleTicket: googleTicket),
      seed: () => googleFilled,
      act: (cubit) => cubit.submit(),
      expect: () => [
        googleFilled.copyWith(status: SignupStatus.submitting),
        googleFilled.copyWith(
          failure: const InvalidSignupTicketAccountFailure(),
        ),
      ],
      verify: (_) => verifyNever(signInWithGoogle.call),
    );
  });

  group('steps', () {
    test('password sign-up has access, personal and confirmation steps', () {
      expect(const SignupState(form: SignupForm(type: UserType.client)).steps, [
        SignupStep.access,
        SignupStep.personal,
        SignupStep.confirmation,
      ]);
    });

    test('drivers get a professional step and Google skips access', () {
      expect(
        const SignupState(
          form: SignupForm(type: UserType.driver),
          googleTicket: googleTicket,
        ).steps,
        [SignupStep.personal, SignupStep.professional, SignupStep.confirmation],
      );
    });

    blocTest<SignupCubit, SignupState>(
      'nextStep shows only the issues of the current step',
      build: buildCubit,
      act: (cubit) => cubit
        ..updateName('Ana')
        ..nextStep(),
      verify: (cubit) {
        expect(cubit.state.stepIndex, 0);
        expect(cubit.state.issues, {
          AccountField.email: AccountFieldIssue.required,
          AccountField.password: AccountFieldIssue.required,
          AccountField.passwordConfirmation: AccountFieldIssue.required,
        });
      },
    );

    blocTest<SignupCubit, SignupState>(
      'nextStep advances when the step is valid',
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm),
      act: (cubit) => cubit.nextStep(),
      expect: () => [
        SignupState(form: validClientSignupForm, status: SignupStatus.checking),
        SignupState(form: validClientSignupForm, stepIndex: 1),
      ],
      verify: (_) => verify(
        () => checkSignupDuplicates(
          validClientSignupForm,
          SignupStep.access.fields,
        ),
      ).called(1),
    );

    blocTest<SignupCubit, SignupState>(
      'nextStep stays and shows every duplicate of the step at once',
      setUp: () => when(() => checkSignupDuplicates(any(), any())).thenAnswer(
        (_) async => const Err(
          AccountValidationFailure({
            AccountField.document: AccountFieldIssue.duplicate,
            AccountField.phone: AccountFieldIssue.duplicate,
            AccountField.email: AccountFieldIssue.duplicate,
          }),
        ),
      ),
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm, stepIndex: 1),
      act: (cubit) => cubit.nextStep(),
      expect: () => [
        SignupState(
          form: validClientSignupForm,
          stepIndex: 1,
          status: SignupStatus.checking,
        ),
        SignupState(
          form: validClientSignupForm,
          stepIndex: 1,
          issues: const {
            AccountField.document: AccountFieldIssue.duplicate,
            AccountField.phone: AccountFieldIssue.duplicate,
          },
        ),
      ],
    );

    blocTest<SignupCubit, SignupState>(
      'nextStep goes on when the check itself fails',
      setUp: () =>
          when(() => checkSignupDuplicates(any(), any()))
              .thenAnswer((_) async => const Err(NetworkAccountFailure())),
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm),
      act: (cubit) => cubit.nextStep(),
      expect: () => [
        SignupState(form: validClientSignupForm, status: SignupStatus.checking),
        SignupState(form: validClientSignupForm, stepIndex: 1),
      ],
    );

    blocTest<SignupCubit, SignupState>(
      'nextStep skips the check when the step has local issues',
      build: buildCubit,
      act: (cubit) => cubit.nextStep(),
      verify: (_) => verifyNever(() => checkSignupDuplicates(any(), any())),
    );

    blocTest<SignupCubit, SignupState>(
      'nextStep keeps issues that belong to other steps',
      build: buildCubit,
      seed: () => SignupState(
        form: validClientSignupForm,
        issues: const {AccountField.document: AccountFieldIssue.duplicate},
      ),
      act: (cubit) => cubit.nextStep(),
      expect: () => [
        SignupState(
          form: validClientSignupForm,
          status: SignupStatus.checking,
          issues: const {AccountField.document: AccountFieldIssue.duplicate},
        ),
        SignupState(
          form: validClientSignupForm,
          stepIndex: 1,
          issues: const {AccountField.document: AccountFieldIssue.duplicate},
        ),
      ],
    );

    blocTest<SignupCubit, SignupState>(
      'previousStep goes back and stops at the first step',
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm, stepIndex: 1),
      act: (cubit) => cubit
        ..previousStep()
        ..previousStep(),
      expect: () => [SignupState(form: validClientSignupForm)],
    );

    blocTest<SignupCubit, SignupState>(
      'jumpToStep navigates directly to an existing step',
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm, stepIndex: 2),
      act: (cubit) => cubit.jumpToStep(SignupStep.access),
      expect: () => [
        SignupState(form: validClientSignupForm, returnsToReview: true),
      ],
    );

    blocTest<SignupCubit, SignupState>(
      'jumpToStep ignores steps outside the flow and while busy',
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm, stepIndex: 2),
      act: (cubit) => cubit.jumpToStep(SignupStep.professional),
      expect: () => <SignupState>[],
    );

    blocTest<SignupCubit, SignupState>(
      'a rejected field sends the user back to its step',
      setUp: () => stubCode(
        const Err(
          AccountValidationFailure({
            AccountField.document: AccountFieldIssue.duplicate,
          }),
        ),
      ),
      build: buildCubit,
      seed: () => SignupState(form: validClientSignupForm, stepIndex: 2),
      act: (cubit) => cubit.submit(),
      expect: () => [
        SignupState(
          form: validClientSignupForm,
          stepIndex: 2,
          status: SignupStatus.submitting,
        ),
        SignupState(
          form: validClientSignupForm,
          stepIndex: 1,
          issues: const {AccountField.document: AccountFieldIssue.duplicate},
          returnsToReview: true,
        ),
      ],
    );
  });

  group('back at the form', () {
    final review = SignupState(form: validClientSignupForm, stepIndex: 2);
    final waiting = review.copyWith(
      status: SignupStatus.awaitingCode,
      signupCode: sentSignupCode,
    );

    blocTest<SignupCubit, SignupState>(
      'returning from the code leaves the review as it was',
      build: buildCubit,
      seed: () => waiting,
      act: (cubit) => cubit.returnFromCode(null),
      expect: () => [review.copyWith(signupCode: sentSignupCode)],
    );

    blocTest<SignupCubit, SignupState>(
      'correcting the e-mail opens the access step at that field',
      build: buildCubit,
      seed: () => waiting,
      act: (cubit) => cubit.returnFromCode(const CorrectEmailExit()),
      expect: () => [
        SignupState(
          form: validClientSignupForm,
          signupCode: sentSignupCode,
          returnsToReview: true,
          focusedField: AccountField.email,
        ),
      ],
    );

    blocTest<SignupCubit, SignupState>(
      'fields refused with the code open their step',
      build: buildCubit,
      seed: () => waiting,
      act: (cubit) => cubit.returnFromCode(
        const RejectedFieldsExit({
          AccountField.document: AccountFieldIssue.duplicate,
        }),
      ),
      expect: () => [
        SignupState(
          form: validClientSignupForm,
          stepIndex: 1,
          signupCode: sentSignupCode,
          returnsToReview: true,
          issues: const {AccountField.document: AccountFieldIssue.duplicate},
        ),
      ],
    );

    test('Continuar and back lead to the review again', () async {
      final cubit = buildCubit()..emit(review);
      addTearDown(cubit.close);

      cubit.jumpToStep(SignupStep.access);
      expect(cubit.state.canLeave, isFalse);
      await cubit.nextStep();
      expect(cubit.state.currentStep, SignupStep.confirmation);
      expect(cubit.state.returnsToReview, isFalse);

      cubit
        ..jumpToStep(SignupStep.access)
        ..previousStep();
      expect(cubit.state.currentStep, SignupStep.confirmation);
    });

    test('Continuar stops at another step with something to fix', () async {
      final cubit = buildCubit()
        ..emit(
          SignupState(
            form: validClientSignupForm,
            returnsToReview: true,
            issues: const {AccountField.phone: AccountFieldIssue.duplicate},
          ),
        );
      addTearDown(cubit.close);

      await cubit.nextStep();

      expect(cubit.state.currentStep, SignupStep.personal);
      expect(cubit.state.returnsToReview, isTrue);
    });

    test('data known to be taken is not sent again', () async {
      final cubit = buildCubit()
        ..emit(
          review.copyWith(
            issues: const {AccountField.phone: AccountFieldIssue.duplicate},
          ),
        );
      addTearDown(cubit.close);

      await cubit.submit();

      expect(cubit.state.currentStep, SignupStep.personal);
      verifyNever(
        () => requestSignupCode(any(), previous: any(named: 'previous')),
      );
    });

    blocTest<SignupCubit, SignupState>(
      'the same e-mail uses the code already sent',
      build: buildCubit,
      seed: () => review.copyWith(signupCode: sentSignupCode),
      act: (cubit) => cubit.submit(),
      expect: () => [waiting],
      verify: (_) => verifyNever(
        () => requestSignupCode(any(), previous: any(named: 'previous')),
      ),
    );

    test('another e-mail gets a new code and says so', () async {
      final newCode = SignupCode(
        email: 'bia@vanep.com.br',
        expiresAt: sentSignupCode.expiresAt,
        resendAt: sentSignupCode.resendAt,
        wasSentNow: true,
      );
      stubCode(Ok(newCode));
      final cubit = buildCubit()
        ..emit(review.copyWith(signupCode: sentSignupCode))
        ..updateEmail('bia@vanep.com.br');
      addTearDown(cubit.close);

      await cubit.submit();

      expect(cubit.state.signupCode, newCode);
      expect(cubit.state.replacesCode, isTrue);
      verify(() => requestSignupCode(any(), previous: sentSignupCode))
          .called(1);
    });

    test('an expired code is asked for again', () async {
      final expired = SignupCode(
        email: 'ana@vanep.com.br',
        expiresAt: signupNow,
        resendAt: signupNow,
      );
      stubCode(Ok(sentSignupCode));
      final cubit = buildCubit()..emit(review.copyWith(signupCode: expired));
      addTearDown(cubit.close);

      await cubit.submit();

      expect(cubit.state.signupCode, sentSignupCode);
    });
  });

  group('sign-up kept on the phone', () {
    final review = SignupState(form: validClientSignupForm, stepIndex: 2);

    void stubDraft(SignupDraft? draft) {
      when(() => findSignupDraft(any())).thenAnswer((_) async => draft);
    }

    test('is saved with the code that was sent', () async {
      stubCode(Ok(sentSignupCode));
      final cubit = buildCubit()..emit(review);
      addTearDown(cubit.close);

      await cubit.submit();

      verify(() => saveSignupDraft(signupDraft)).called(1);
    });

    test('is saved again when the code changes', () {
      final cubit = buildCubit()..emit(review);
      addTearDown(cubit.close);

      cubit.updateSignupCode(sentSignupCode);

      verify(() => saveSignupDraft(signupDraft)).called(1);
    });

    test('comes back filled in, asks the password and leads to the '
        'review', () async {
      stubDraft(signupDraft);
      final cubit = buildCubit();
      addTearDown(cubit.close);

      await cubit.restoreDraft();

      expect(cubit.state.form, signupDraft.form);
      expect(cubit.state.signupCode, sentSignupCode);
      expect(cubit.state.isRestored, isTrue);
      expect(cubit.state.currentStep, SignupStep.access);
      expect(cubit.state.canLeave, isTrue);

      cubit
        ..updatePassword('Secret@1')
        ..updatePasswordConfirmation('Secret@1');
      await cubit.nextStep();

      expect(cubit.state.currentStep, SignupStep.confirmation);
      expect(cubit.state.isRestored, isFalse);
    });

    test('does not write over what the person already typed', () async {
      stubDraft(signupDraft);
      final cubit = buildCubit();
      addTearDown(cubit.close);

      final restoring = cubit.restoreDraft();
      cubit.updateName('Bia');
      await restoring;

      expect(cubit.state.form.name, 'Bia');
      expect(cubit.state.isRestored, isFalse);
    });

    test('is not looked for in a Google sign-up', () async {
      final cubit = buildCubit(googleTicket: googleTicket);
      addTearDown(cubit.close);

      await cubit.restoreDraft();

      verifyNever(() => findSignupDraft(any()));
    });

    test('is removed when the person gives up on it', () {
      buildCubit()
        ..emit(review.copyWith(signupCode: sentSignupCode))
        ..discardDraft();

      verify(removeSignupDraft.call).called(1);
    });

    test('of another type survives a sign-up that asked for no code', () {
      buildCubit().discardDraft();

      verifyNever(removeSignupDraft.call);
    });
  });

  group('leaving the screen during Google sign-up', () {
    final session = FakeAuthSession();
    late Completer<Result<AccountFailure, void>> completionAnswer;
    late Completer<Result<AuthFailure, AuthSession>> googleAnswer;

    setUp(() {
      completionAnswer = Completer();
      googleAnswer = Completer();
      when(
        () => completeGoogleSignup(
          ticket: any(named: 'ticket'),
          form: any(named: 'form'),
        ),
      ).thenAnswer((_) => completionAnswer.future);
      when(() => signInWithGoogle()).thenAnswer((_) => googleAnswer.future);
    });

    test('a rejection that arrives after leaving is ignored', () async {
      final cubit = buildCubit(googleTicket: googleTicket);

      final pending = cubit.submit();
      await cubit.close();
      completionAnswer.complete(const Err(InvalidSignupTicketAccountFailure()));

      await expectLater(pending, completes);
    });

    test('a completion that arrives after leaving does not reopen '
        'Google', () async {
      final cubit = buildCubit(googleTicket: googleTicket);

      final pending = cubit.submit();
      await cubit.close();
      completionAnswer.complete(const Ok(null));
      await pending;

      verifyNever(() => signInWithGoogle());
      expect(startedSessions, isEmpty);
    });

    test('a Google sign-in that ends after leaving still starts the '
        'session', () async {
      final cubit = buildCubit(googleTicket: googleTicket);

      final pending = cubit.submit();
      completionAnswer.complete(const Ok(null));
      await Future<void>.delayed(Duration.zero);
      await cubit.close();
      googleAnswer.complete(Ok(session));
      await pending;

      expect(startedSessions, [session]);
    });

    test(
      'a failed Google sign-in that ends after leaving is ignored',
      () async {
        final cubit = buildCubit(googleTicket: googleTicket);

        final pending = cubit.submit();
        completionAnswer.complete(const Ok(null));
        await Future<void>.delayed(Duration.zero);
        await cubit.close();
        googleAnswer.complete(const Err(NetworkAuthFailure()));

        await expectLater(pending, completes);
        expect(startedSessions, isEmpty);
      },
    );
  });

  group('leaving the screen during password sign-up', () {
    late Completer<Result<AccountFailure, SignupCode>> answer;

    setUp(() {
      answer = Completer();
      when(() => requestSignupCode(any())).thenAnswer((_) => answer.future);
    });

    SignupCubit filledCubit() => buildCubit()..emit(filled);

    test('a failure that arrives after leaving is ignored', () async {
      final cubit = filledCubit();

      final pending = cubit.submit();
      await cubit.close();
      answer.complete(const Err(NetworkAccountFailure()));

      await expectLater(pending, completes);
    });

    test('a success that arrives after leaving is ignored', () async {
      final cubit = filledCubit();

      final pending = cubit.submit();
      await cubit.close();
      answer.complete(Ok(sentSignupCode));

      await expectLater(pending, completes);
    });
  });

  blocTest<SignupCubit, SignupState>(
    'updateGender(null) clears a chosen gender',
    build: buildCubit,
    act: (cubit) => cubit
      ..updateGender(Gender.female)
      ..updateGender(null),
    verify: (cubit) => expect(cubit.state.form.gender, isNull),
  );
}
