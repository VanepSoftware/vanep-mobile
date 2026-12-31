import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/auth/data/mappers/account_failure_mapper.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

DioException accountApiError(int status, Object? body) {
  final options = RequestOptions(path: '/api/auth/signup/client');
  return DioException(
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: body,
    ),
  );
}

Map<String, Object?> problemDetail(
  int status,
  String code, {
  String detail = 'texto do servidor',
  String? field,
  List<Map<String, String>> errors = const [],
}) => {
  'status': status,
  'title': 'Error',
  'detail': detail,
  'code': code,
  'field': ?field,
  if (errors.isNotEmpty) 'errors': errors,
};

void main() {
  test('no response is a network failure', () {
    final error = DioException(
      requestOptions: RequestOptions(path: '/api/auth/signup/client'),
      message: 'offline',
    );

    expect(mapAccountFailure(error), const NetworkAccountFailure('offline'));
  });

  test('429 is a too many requests failure', () {
    expect(
      mapAccountFailure(accountApiError(429, 'Muitas tentativas.')),
      const TooManyRequestsAccountFailure(),
    );
    expect(
      mapAccountFailure(
        accountApiError(429, problemDetail(429, 'request.rate_limited')),
      ),
      const TooManyRequestsAccountFailure(),
    );
  });

  test('validation.failed marks every known field as rejected', () {
    final error = accountApiError(
      400,
      problemDetail(
        400,
        'validation.failed',
        errors: const [
          {
            'field': 'name',
            'code': 'auth.signup.name.required',
            'message': 'Informe o nome.',
          },
          {
            'field': 'document',
            'code': 'auth.signup.document.invalid',
            'message': 'CPF inválido.',
          },
          {
            'field': 'driverFieldsComplete',
            'code': 'auth.signup.driver.fields.required',
            'message': 'Informe o valor base.',
          },
          {'field': 'somethingElse', 'message': '?'},
        ],
      ),
    );

    expect(
      mapAccountFailure(error),
      const AccountValidationFailure({
        AccountField.name: AccountFieldIssue.rejected,
        AccountField.document: AccountFieldIssue.rejected,
      }),
    );
  });

  test('maps user.email.plus_not_allowed to emailPlusNotAllowed', () {
    final error = accountApiError(
      400,
      problemDetail(
        400,
        'validation.failed',
        errors: const [
          {
            'field': 'email',
            'code': 'user.email.plus_not_allowed',
            'message': 'E-mails com "+" não são aceitos.',
          },
        ],
      ),
    );

    expect(
      mapAccountFailure(error),
      const AccountValidationFailure({
        AccountField.email: AccountFieldIssue.emailPlusNotAllowed,
      }),
    );
  });

  test('duplicates mark the e-mail or the document', () {
    expect(
      mapAccountFailure(
        accountApiError(
          409,
          problemDetail(409, 'auth.signup.email.duplicate', field: 'email'),
        ),
      ),
      const AccountValidationFailure({
        AccountField.email: AccountFieldIssue.duplicate,
      }),
    );
    expect(
      mapAccountFailure(
        accountApiError(
          409,
          problemDetail(
            409,
            'auth.signup.document.duplicate',
            field: 'document',
          ),
        ),
      ),
      const AccountValidationFailure({
        AccountField.document: AccountFieldIssue.duplicate,
      }),
    );
  });

  test('duplicates list every field the API reports at once', () {
    expect(
      mapAccountFailure(
        accountApiError(
          409,
          problemDetail(
            409,
            'auth.signup.email.duplicate',
            field: 'email',
            errors: const [
              {'field': 'email', 'message': 'x'},
              {'field': 'document', 'message': 'x'},
              {'field': 'phone', 'message': 'x'},
            ],
          ),
        ),
      ),
      const AccountValidationFailure({
        AccountField.email: AccountFieldIssue.duplicate,
        AccountField.document: AccountFieldIssue.duplicate,
        AccountField.phone: AccountFieldIssue.duplicate,
      }),
    );
    expect(
      mapAccountFailure(
        accountApiError(
          409,
          problemDetail(409, 'auth.signup.phone.duplicate', field: 'phone'),
        ),
      ),
      const AccountValidationFailure({
        AccountField.phone: AccountFieldIssue.duplicate,
      }),
    );
  });

  test(
    'invalid_code and invalid_signup_ticket ProblemDetail codes map cleanly',
    () {
      expect(
        mapAccountFailure(
          accountApiError(400, problemDetail(400, 'auth.error.invalid_code')),
        ),
        const InvalidCodeAccountFailure(),
      );
      expect(
        mapAccountFailure(
          accountApiError(
            400,
            problemDetail(400, 'auth.error.invalid_signup_ticket'),
          ),
        ),
        const InvalidSignupTicketAccountFailure(),
      );
    },
  );

  test('the waits for a sign-up code say until when', () {
    const retryAfter = '2026-12-31T13:00:40Z';
    AccountFailure failureOf(String code, {String? retryAfter}) =>
        mapAccountFailure(
          accountApiError(429, {
            ...problemDetail(429, code),
            'retryAfter': ?retryAfter,
          }),
        );

    expect(
      failureOf('auth.signup.code.cooldown', retryAfter: retryAfter),
      SignupCodeCooldownAccountFailure(DateTime.utc(2026, 12, 31, 13, 0, 40)),
    );
    expect(
      failureOf('auth.signup.code.daily_limit', retryAfter: retryAfter),
      SignupCodeLimitAccountFailure(DateTime.utc(2026, 12, 31, 13, 0, 40)),
    );
    expect(
      failureOf('auth.signup.code.cooldown'),
      const TooManyRequestsAccountFailure(),
    );
  });

  test('an unknown code on a 429 is unexpected, not rate limited', () {
    expect(
      mapAccountFailure(
        accountApiError(429, problemDetail(429, 'unknown.rate_code')),
      ),
      const UnexpectedAccountFailure('unknown.rate_code'),
    );
  });

  test('legacy auth codes and unknown bodies map to unexpected', () {
    expect(
      mapAccountFailure(accountApiError(500, '<html>')),
      const UnexpectedAccountFailure('http_500'),
    );
    expect(
      mapAccountFailure(accountApiError(400, problemDetail(400, 'mystery'))),
      const UnexpectedAccountFailure('mystery'),
    );
    expect(
      mapAccountFailure(
        accountApiError(409, problemDetail(409, 'email_duplicate')),
      ),
      const UnexpectedAccountFailure('email_duplicate'),
    );
  });
}
