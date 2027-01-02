import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

AccountFailure mapAccountFailure(DioException error) {
  final problem = ApiProblem.fromDioException(error);
  if (problem.isNetworkFailure) return NetworkAccountFailure(error.message);
  if (problem.hasCode(ApiErrorCodes.requestRateLimited) ||
      (problem.code == null && problem.status == 429)) {
    return const TooManyRequestsAccountFailure();
  }

  final retryAfter = problem.readDateTimeExtra('retryAfter');
  if (retryAfter != null) {
    if (problem.hasCode(ApiErrorCodes.authSignupCodeCooldown)) {
      return SignupCodeCooldownAccountFailure(retryAfter);
    }
    if (problem.hasCode(ApiErrorCodes.authSignupCodeDailyLimit)) {
      return SignupCodeLimitAccountFailure(retryAfter);
    }
  }

  if (error.response?.data is! Map) {
    return UnexpectedAccountFailure('http_${problem.status}');
  }

  return switch (problem.code) {
    ApiErrorCodes.validationFailed => AccountValidationFailure(
      rejectedFieldsOf(problem.errors, fallbackField: problem.field),
    ),
    ApiErrorCodes.authSignupEmailDuplicate ||
    ApiErrorCodes.authSignupDocumentDuplicate ||
    ApiErrorCodes.authSignupPhoneDuplicate => AccountValidationFailure(
      duplicateFieldsOf(problem.code, problem.errors),
    ),
    ApiErrorCodes.authPasswordCurrentIncorrect =>
      const AccountValidationFailure({
        AccountField.currentPassword: AccountFieldIssue.incorrect,
      }),
    ApiErrorCodes.authErrorInvalidCode => const InvalidCodeAccountFailure(),
    ApiErrorCodes.authErrorInvalidSignupTicket =>
      const InvalidSignupTicketAccountFailure(),
    ApiErrorCodes.authSignupCodeCooldown ||
    ApiErrorCodes.authSignupCodeDailyLimit ||
    ApiErrorCodes.authPasswordChangeLocked =>
      const TooManyRequestsAccountFailure(),
    final code => UnexpectedAccountFailure(code ?? 'http_${problem.status}'),
  };
}

/// The API lists every duplicated field in `errors`; the code names the
/// first one, so it still works if the list is missing.
Map<AccountField, AccountFieldIssue> duplicateFieldsOf(
  String? code,
  List<ApiProblemFieldError> errors,
) {
  final fromErrors = {
    for (final error in errors)
      ?AccountField.fromApi(error.field): AccountFieldIssue.duplicate,
  };
  if (fromErrors.isNotEmpty) return fromErrors;
  final field = switch (code) {
    ApiErrorCodes.authSignupEmailDuplicate => AccountField.email,
    ApiErrorCodes.authSignupDocumentDuplicate => AccountField.document,
    _ => AccountField.phone,
  };
  return {field: AccountFieldIssue.duplicate};
}

Map<AccountField, AccountFieldIssue> rejectedFieldsOf(
  List<ApiProblemFieldError> errors, {
  String? fallbackField,
}) {
  final mapped = {
    for (final error in errors)
      ?AccountField.fromApi(error.field):
          error.code == ApiErrorCodes.userEmailPlusNotAllowed
          ? AccountFieldIssue.emailPlusNotAllowed
          : AccountFieldIssue.rejected,
  };
  if (mapped.isEmpty && fallbackField != null) {
    final parsed = AccountField.fromApi(fallbackField);
    if (parsed != null) return {parsed: AccountFieldIssue.rejected};
  }
  return mapped;
}
