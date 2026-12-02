import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/data/dtos/auth_api_error_dto.dart';

AccountFailure mapAccountFailure(DioException error) {
  final problem = ApiProblem.fromDioException(error);
  if (problem.isNetworkFailure) return NetworkAccountFailure(error.message);
  if (problem.hasCode(ApiErrorCodes.requestRateLimited) ||
      (problem.code == null && problem.status == 429)) {
    return const TooManyRequestsAccountFailure();
  }

  final body = error.response?.data;
  if (body is! Map) {
    return UnexpectedAccountFailure('http_${problem.status}');
  }

  final envelope = AuthApiErrorDto.fromJson(Map<String, Object?>.from(body));
  return switch (envelope.code) {
    ApiErrorCodes.legacyAuthValidationError ||
    ApiErrorCodes.validationFailed => AccountValidationFailure(
      rejectedFieldsOf(envelope.errors, fallbackField: envelope.field),
    ),
    ApiErrorCodes.legacyAuthEmailDuplicate ||
    ApiErrorCodes.legacyAuthDocumentDuplicate ||
    ApiErrorCodes.legacyAuthPhoneDuplicate ||
    ApiErrorCodes.authSignupEmailDuplicate ||
    ApiErrorCodes.authSignupDocumentDuplicate ||
    ApiErrorCodes.authSignupPhoneDuplicate => AccountValidationFailure(
      duplicateFieldsOf(envelope.code, envelope.errors),
    ),
    ApiErrorCodes.legacyAuthInvalidCode ||
    ApiErrorCodes.authErrorInvalidCode => const InvalidCodeAccountFailure(),
    ApiErrorCodes.legacyAuthInvalidSignupTicket ||
    ApiErrorCodes.authErrorInvalidSignupTicket =>
      const InvalidSignupTicketAccountFailure(),
    final code => UnexpectedAccountFailure(code ?? 'http_${problem.status}'),
  };
}

/// The API lists every duplicated field in `errors`; the code names the
/// first one, so it still works if the list is missing.
Map<AccountField, AccountFieldIssue> duplicateFieldsOf(
  String? code,
  List<AuthApiFieldErrorDto> errors,
) {
  final fromErrors = {
    for (final error in errors)
      ?AccountField.fromApi(error.field): AccountFieldIssue.duplicate,
  };
  if (fromErrors.isNotEmpty) return fromErrors;
  final field = switch (code) {
    ApiErrorCodes.legacyAuthEmailDuplicate ||
    ApiErrorCodes.authSignupEmailDuplicate => AccountField.email,
    ApiErrorCodes.legacyAuthDocumentDuplicate ||
    ApiErrorCodes.authSignupDocumentDuplicate => AccountField.document,
    _ => AccountField.phone,
  };
  return {field: AccountFieldIssue.duplicate};
}

Map<AccountField, AccountFieldIssue> rejectedFieldsOf(
  List<AuthApiFieldErrorDto> errors, {
  String? fallbackField,
}) {
  final mapped = {
    for (final error in errors)
      ?AccountField.fromApi(error.field): AccountFieldIssue.rejected,
  };
  if (mapped.isEmpty && fallbackField != null) {
    final parsed = AccountField.fromApi(fallbackField);
    if (parsed != null) return {parsed: AccountFieldIssue.rejected};
  }
  return mapped;
}
