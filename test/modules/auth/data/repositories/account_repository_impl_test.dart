import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/auth/data/repositories/account_repository_impl.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/data/dtos/signup_code_response_dto.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';

import '../../account_fixtures.dart';
import '../auth_data_mocks.dart';

void main() {
  final now = DateTime(2026, 12, 31, 10);
  late MockAccountRemoteDataSource remote;
  late MockUserProfileRemoteDataSource profileRemote;
  late AccountRepositoryImpl repository;

  setUpAll(registerAuthDataFallbacks);

  setUp(() {
    remote = MockAccountRemoteDataSource();
    profileRemote = MockUserProfileRemoteDataSource();
    repository = AccountRepositoryImpl(
      remote: remote,
      profileRemote: profileRemote,
      clock: () => now,
    );
  });

  test('signUp succeeds when the API accepts the form', () async {
    when(() => remote.signUp(any(), code: any(named: 'code')))
        .thenAnswer((_) async {});

    final result = await repository.signUp(
      validClientSignupForm,
      code: '123456',
    );

    expect(result.isOk, isTrue);
  });

  test('signUp maps the API envelope to a failure', () async {
    final options = RequestOptions(path: '/api/auth/signup/client');
    when(() => remote.signUp(any(), code: any(named: 'code'))).thenThrow(
      DioException(
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 409,
          data: {
            'status': 409,
            'code': 'auth.signup.email.duplicate',
            'detail': 'x',
            'field': 'email',
          },
        ),
      ),
    );

    final result = await repository.signUp(
      validClientSignupForm,
      code: '123456',
    );

    expect(
      result.errorOrNull,
      const AccountValidationFailure({
        AccountField.email: AccountFieldIssue.duplicate,
      }),
    );
  });

  test('requestSignupCode counts the times from now', () async {
    when(() => remote.requestSignupCode(any())).thenAnswer(
      (_) async => const SignupCodeResponseDto(
        expiresInSeconds: 1800,
        resendInSeconds: 60,
      ),
    );

    final result = await repository.requestSignupCode(
      validClientSignupForm.copyWith(email: ' ana@vanep.com.br '),
    );

    expect(
      result.valueOrNull,
      SignupCode(
        email: 'ana@vanep.com.br',
        expiresAt: DateTime(2026, 12, 31, 10, 30),
        resendAt: DateTime(2026, 12, 31, 10, 1),
        wasSentNow: true,
      ),
    );
  });

  test('checkSignupDuplicates maps every duplicated field', () async {
    final options = RequestOptions(path: '/api/auth/signup/check');
    when(
      () => remote.checkSignupDuplicates(
        email: any(named: 'email'),
        document: any(named: 'document'),
        phone: any(named: 'phone'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 409,
          data: {
            'status': 409,
            'code': 'auth.signup.document.duplicate',
            'detail': 'x',
            'field': 'document',
            'errors': [
              {'field': 'document', 'message': 'x'},
              {'field': 'phone', 'message': 'x'},
            ],
          },
        ),
      ),
    );

    final result = await repository.checkSignupDuplicates(
      document: '52998224725',
      phone: '11999990000',
    );

    expect(
      result.errorOrNull,
      const AccountValidationFailure({
        AccountField.document: AccountFieldIssue.duplicate,
        AccountField.phone: AccountFieldIssue.duplicate,
      }),
    );
  });

  test('verifyEmail maps auth.error.invalid_code', () async {
    final options = RequestOptions(path: '/api/auth/email/verify');
    when(
      () => remote.verifyEmail(
        email: any(named: 'email'),
        code: any(named: 'code'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 400,
          data: {
            'status': 400,
            'code': 'auth.error.invalid_code',
            'detail': 'x',
          },
        ),
      ),
    );

    final result = await repository.verifyEmail(
      email: 'ana@vanep.com.br',
      code: '000000',
    );

    expect(result.errorOrNull, const InvalidCodeAccountFailure());
  });

  test('resendEmailVerification succeeds on 202', () async {
    when(() => remote.resendEmailVerification(any())).thenAnswer((_) async {});

    final result = await repository.resendEmailVerification('ana@vanep.com.br');

    expect(result.isOk, isTrue);
  });

  test('completeGoogleSignup maps an expired ticket', () async {
    final options = RequestOptions(path: '/api/auth/signup/complete');
    when(
      () => remote.completeGoogleSignup(
        ticket: any(named: 'ticket'),
        form: any(named: 'form'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 400,
          data: {
            'status': 400,
            'code': 'auth.error.invalid_signup_ticket',
            'detail': 'x',
          },
        ),
      ),
    );

    final result = await repository.completeGoogleSignup(
      ticket: 'ticket-1',
      form: validClientSignupForm,
    );

    expect(result.errorOrNull, const InvalidSignupTicketAccountFailure());
  });

  test('requestPasswordReset succeeds on 202', () async {
    when(() => remote.requestPasswordReset(any())).thenAnswer((_) async {});

    final result = await repository.requestPasswordReset('ana@vanep.com.br');

    expect(result.isOk, isTrue);
  });

  test('resetPassword maps auth.error.invalid_code', () async {
    final options = RequestOptions(path: '/api/auth/password/reset');
    when(
      () => remote.resetPassword(
        email: any(named: 'email'),
        code: any(named: 'code'),
        newPassword: any(named: 'newPassword'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 400,
          data: {
            'status': 400,
            'code': 'auth.error.invalid_code',
            'detail': 'x',
          },
        ),
      ),
    );

    final result = await repository.resetPassword(
      email: 'ana@vanep.com.br',
      code: '000000',
      newPassword: 'nova-senha',
    );

    expect(result.errorOrNull, const InvalidCodeAccountFailure());
  });

  group('changePassword', () {
    void stubAnswer(Future<void> Function() answer) => when(
      () => profileRemote.changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
      ),
    ).thenAnswer((_) => answer());

    Future<AccountFailure?> failureOf(int status, String code) async {
      final options = RequestOptions(path: '/api/user/me/password');
      stubAnswer(
        () async => throw DioException(
          requestOptions: options,
          response: Response<Object?>(
            requestOptions: options,
            statusCode: status,
            data: {'status': status, 'code': code, 'detail': 'x'},
          ),
        ),
      );
      final result = await repository.changePassword(
        currentPassword: 'antiga',
        newPassword: 'Nova@1234',
      );
      return result.errorOrNull;
    }

    test('sends the request as the signed-in person', () async {
      stubAnswer(() async {});

      final result = await repository.changePassword(
        currentPassword: 'antiga',
        newPassword: 'Nova@1234',
      );

      expect(result.isOk, isTrue);
      verify(
        () => profileRemote.changePassword(
          currentPassword: 'antiga',
          newPassword: 'Nova@1234',
        ),
      ).called(1);
      verifyZeroInteractions(remote);
    });

    test('a wrong current password is an issue of its field', () async {
      expect(
        await failureOf(400, 'auth.password.current.incorrect'),
        const AccountValidationFailure({
          AccountField.currentPassword: AccountFieldIssue.incorrect,
        }),
      );
    });

    test('the lock after wrong passwords asks to wait', () async {
      expect(
        await failureOf(429, 'auth.password.change.locked'),
        const TooManyRequestsAccountFailure(),
      );
    });
  });
}
