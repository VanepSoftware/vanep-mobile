import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_state.dart';

import 'auth_presentation_mocks.dart';

void main() {
  late MockChangePassword changePassword;
  late Completer<Result<AccountFailure, void>> answer;

  const filled = ChangePasswordState(
    currentPassword: 'antiga',
    newPassword: 'Nova@1234',
    confirmation: 'Nova@1234',
  );
  const wrongCurrentPassword = {
    AccountField.currentPassword: AccountFieldIssue.incorrect,
  };

  setUp(() {
    changePassword = MockChangePassword();
    answer = Completer();
    when(
      () => changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
        confirmation: any(named: 'confirmation'),
      ),
    ).thenAnswer((_) => answer.future);
  });

  ChangePasswordCubit buildCubit() =>
      ChangePasswordCubit(changePassword: changePassword);

  test('saving needs the three fields filled in', () {
    expect(const ChangePasswordState().canSubmit, isFalse);
    expect(filled.copyWith(currentPassword: '').canSubmit, isFalse);
    expect(filled.canSubmit, isTrue);
    expect(
      filled.copyWith(status: ChangePasswordStatus.submitting).canSubmit,
      isFalse,
    );
  });

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'completes when the API accepts the change',
    build: buildCubit,
    seed: () => filled,
    act: (cubit) {
      answer.complete(const Ok(null));
      return cubit.submit();
    },
    expect: () => [
      filled.copyWith(status: ChangePasswordStatus.submitting),
      filled.copyWith(status: ChangePasswordStatus.completed),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'a wrong current password keeps what was typed',
    build: buildCubit,
    seed: () => filled,
    act: (cubit) {
      answer.complete(
        const Err(AccountValidationFailure(wrongCurrentPassword)),
      );
      return cubit.submit();
    },
    expect: () => [
      filled.copyWith(status: ChangePasswordStatus.submitting),
      filled.copyWith(issues: wrongCurrentPassword),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'other failures are kept to be shown, and go away on the next try',
    build: buildCubit,
    seed: () => filled,
    act: (cubit) async {
      answer.complete(const Err(TooManyRequestsAccountFailure()));
      await cubit.submit();
      await cubit.submit();
    },
    expect: () => [
      filled.copyWith(status: ChangePasswordStatus.submitting),
      filled.copyWith(failure: const TooManyRequestsAccountFailure()),
      filled.copyWith(status: ChangePasswordStatus.submitting),
      filled.copyWith(failure: const TooManyRequestsAccountFailure()),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'a new try drops the issues of the last one',
    build: buildCubit,
    seed: () => filled.copyWith(issues: wrongCurrentPassword),
    act: (cubit) {
      answer.complete(const Err(TooManyRequestsAccountFailure()));
      return cubit.submit();
    },
    expect: () => [
      filled.copyWith(status: ChangePasswordStatus.submitting),
      filled.copyWith(failure: const TooManyRequestsAccountFailure()),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'typing clears the issue of the edited field',
    build: buildCubit,
    seed: () => filled.copyWith(
      issues: const {
        AccountField.currentPassword: AccountFieldIssue.incorrect,
        AccountField.password: AccountFieldIssue.tooShort,
        AccountField.passwordConfirmation: AccountFieldIssue.mismatch,
      },
    ),
    act: (cubit) => cubit
      ..updateCurrentPassword('a')
      ..updateNewPassword('b')
      ..updateConfirmation('c'),
    expect: () => [
      filled.copyWith(
        currentPassword: 'a',
        issues: const {
          AccountField.password: AccountFieldIssue.tooShort,
          AccountField.passwordConfirmation: AccountFieldIssue.mismatch,
        },
      ),
      filled.copyWith(
        currentPassword: 'a',
        newPassword: 'b',
        issues: const {
          AccountField.passwordConfirmation: AccountFieldIssue.mismatch,
        },
      ),
      const ChangePasswordState(
        currentPassword: 'a',
        newPassword: 'b',
        confirmation: 'c',
      ),
    ],
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'saving twice sends one request',
    build: buildCubit,
    seed: () => filled,
    act: (cubit) async {
      final first = cubit.submit();
      await cubit.submit();
      answer.complete(const Ok(null));
      await first;
    },
    verify: (_) => verify(
      () => changePassword(
        currentPassword: 'antiga',
        newPassword: 'Nova@1234',
        confirmation: 'Nova@1234',
      ),
    ).called(1),
  );

  blocTest<ChangePasswordCubit, ChangePasswordState>(
    'an answer that arrives after leaving is ignored',
    build: buildCubit,
    seed: () => filled,
    act: (cubit) async {
      final pending = cubit.submit();
      await cubit.close();
      answer.complete(const Ok(null));
      await pending;
    },
    expect: () => [filled.copyWith(status: ChangePasswordStatus.submitting)],
  );
}
