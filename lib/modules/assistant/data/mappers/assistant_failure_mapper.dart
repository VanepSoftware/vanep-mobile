import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/modules/assistant/domain/failures/assistant_failure.dart';

const Map<String, AssistantFailure> _failuresByCode = {
  ApiErrorCodes.assistantInviteExpired: AssistantFailure.expiredInvite,
  ApiErrorCodes.assistantInviteNotPending: AssistantFailure.alreadyUsedInvite,
  ApiErrorCodes.authUnauthenticated: AssistantFailure.unauthorized,
  ApiErrorCodes.authForbidden: AssistantFailure.unauthorized,
  ApiErrorCodes.assistantInviteForbidden: AssistantFailure.unauthorized,
  ApiErrorCodes.assistantLinkForbidden: AssistantFailure.unauthorized,
  ApiErrorCodes.assistantInviteEmailNotFound:
      AssistantFailure.invalidInviteCode,
  ApiErrorCodes.validationFailed: AssistantFailure.invalidPersonalData,
  ApiErrorCodes.requestBodyUnreadable: AssistantFailure.invalidPersonalData,
  ApiErrorCodes.requestParameterInvalid: AssistantFailure.invalidPersonalData,
  ApiErrorCodes.assistantInviteEmailInvalid:
      AssistantFailure.invalidPersonalData,
  ApiErrorCodes.userEmailPlusNotAllowed: AssistantFailure.invalidPersonalData,
  ApiErrorCodes.assistantInviteEmailRequired:
      AssistantFailure.invalidPersonalData,
  ApiErrorCodes.assistantInviteWrongUserType:
      AssistantFailure.invalidPersonalData,
  ApiErrorCodes.assistantInviteNotUnlinked:
      AssistantFailure.invalidPersonalData,
  ApiErrorCodes.authSignupEmailDuplicate: AssistantFailure.invalidPersonalData,
  ApiErrorCodes.authSignupDocumentDuplicate:
      AssistantFailure.invalidPersonalData,
};

const Set<String> _contextualNotFoundCodes = {
  ApiErrorCodes.assistantInviteNotFound,
  ApiErrorCodes.assistantProfileNotFound,
  ApiErrorCodes.assistantNotFound,
  ApiErrorCodes.userAccountNotFound,
  ApiErrorCodes.tripNotFound,
  ApiErrorCodes.requestRouteNotFound,
};

AssistantFailure mapAssistantFailure(
  DioException exception, {
  AssistantFailure notFound = AssistantFailure.invalidInviteCode,
}) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return AssistantFailure.network;

  final code = problem.code;
  if (code != null) {
    final mapped = _failuresByCode[code];
    if (mapped != null) return mapped;
    if (_contextualNotFoundCodes.contains(code)) return notFound;
  }

  return AssistantFailure.unexpected;
}
