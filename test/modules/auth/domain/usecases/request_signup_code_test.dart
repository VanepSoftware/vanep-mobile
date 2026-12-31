import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/request_signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';

import '../../account_fixtures.dart';
import '../../auth_mocks.dart';

void main() {
  late MockAccountRepository repository;
  late RequestSignupCode requestSignupCode;

  setUpAll(registerAuthFallbacks);

  setUp(() {
    repository = MockAccountRepository();
    requestSignupCode = RequestSignupCode(repository, clock: () => signupNow);
  });

  void stubAnswer(Result<AccountFailure, SignupCode> answer) {
    when(() => repository.requestSignupCode(any()))
        .thenAnswer((_) async => answer);
  }

  test('answers with the code that was sent', () async {
    stubAnswer(Ok(sentSignupCode));

    final result = await requestSignupCode(validClientSignupForm);

    expect(result.valueOrNull, sentSignupCode);
  });

  test('an incomplete form does not reach the API', () async {
    final result = await requestSignupCode(
      validClientSignupForm.copyWith(document: ''),
    );

    expect(
      result.errorOrNull,
      const AccountValidationFailure({
        AccountField.document: AccountFieldIssue.required,
      }),
    );
    verifyNever(() => repository.requestSignupCode(any()));
  });

  test('other failures go through', () async {
    stubAnswer(const Err(NetworkAccountFailure()));

    final result = await requestSignupCode(validClientSignupForm);

    expect(result.errorOrNull, const NetworkAccountFailure());
  });

  group('while the API asks to wait', () {
    final retryAfter = signupNow.add(const Duration(seconds: 40));

    setUp(() => stubAnswer(Err(SignupCodeCooldownAccountFailure(retryAfter))));

    test('the code sent before keeps its expiry', () async {
      final result = await requestSignupCode(
        validClientSignupForm,
        previous: sentSignupCode,
      );

      expect(
        result.valueOrNull,
        SignupCode(
          email: 'ana@vanep.com.br',
          expiresAt: sentSignupCode.expiresAt,
          resendAt: retryAfter,
        ),
      );
    });

    test(
      'a code this phone does not know is trusted until the next one',
      () async {
        final result = await requestSignupCode(
          validClientSignupForm.copyWith(email: 'outra@vanep.com.br'),
          previous: sentSignupCode,
        );

        expect(
          result.valueOrNull,
          SignupCode(
            email: 'outra@vanep.com.br',
            expiresAt: retryAfter,
            resendAt: retryAfter,
          ),
        );
      },
    );

    test('a phone clock that is behind does not stretch the wait', () async {
      stubAnswer(
        Err(
          SignupCodeCooldownAccountFailure(
            signupNow.add(const Duration(hours: 1)),
          ),
        ),
      );

      final result = await requestSignupCode(validClientSignupForm);

      expect(
        result.valueOrNull?.resendAt,
        signupNow.add(const Duration(minutes: 1)),
      );
    });
  });

  test('a phone clock that is ahead still waits for the next code', () async {
    stubAnswer(
      Err(
        SignupCodeCooldownAccountFailure(
          signupNow.subtract(const Duration(minutes: 1)),
        ),
      ),
    );

    final result = await requestSignupCode(validClientSignupForm);

    expect(
      result.valueOrNull?.resendAt,
      signupNow.add(const Duration(minutes: 1)),
    );
  });

  test('the daily limit says when the next code can be asked for', () async {
    final tomorrow = signupNow.add(const Duration(hours: 20));
    stubAnswer(Err(SignupCodeLimitAccountFailure(tomorrow)));

    final result = await requestSignupCode(
      validClientSignupForm,
      previous: sentSignupCode,
    );

    expect(
      result.valueOrNull,
      SignupCode(
        email: 'ana@vanep.com.br',
        expiresAt: sentSignupCode.expiresAt,
        resendAt: tomorrow,
        isLimited: true,
      ),
    );
  });
}
