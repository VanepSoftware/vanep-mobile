import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/modules/assistant/data/mappers/assistant_failure_mapper.dart';
import 'package:vanep_mobile/modules/assistant/domain/failures/assistant_failure.dart';

DioException _error(int? statusCode, [Object? data]) {
  final options = RequestOptions(path: '/api/assistant/invites');
  return DioException(
    requestOptions: options,
    response: statusCode == null
        ? null
        : Response<Object?>(
            requestOptions: options,
            statusCode: statusCode,
            data: data,
          ),
  );
}

void main() {
  test('maps known ProblemDetail codes strictly', () {
    expect(
      mapAssistantFailure(
        _error(410, {'code': ApiErrorCodes.assistantInviteExpired}),
      ),
      AssistantFailure.expiredInvite,
    );
    expect(
      mapAssistantFailure(
        _error(409, {'code': ApiErrorCodes.assistantInviteNotPending}),
      ),
      AssistantFailure.alreadyUsedInvite,
    );
    expect(
      mapAssistantFailure(
        _error(404, {'code': ApiErrorCodes.assistantInviteNotFound}),
      ),
      AssistantFailure.invalidInviteCode,
    );
    expect(
      mapAssistantFailure(
        _error(404, {'code': ApiErrorCodes.tripNotFound}),
        notFound: AssistantFailure.routeUnavailable,
      ),
      AssistantFailure.routeUnavailable,
    );
    expect(
      mapAssistantFailure(
        _error(404, {'code': ApiErrorCodes.assistantInviteEmailNotFound}),
      ),
      AssistantFailure.invalidInviteCode,
    );
    expect(
      mapAssistantFailure(
        _error(403, {'code': ApiErrorCodes.assistantInviteForbidden}),
      ),
      AssistantFailure.unauthorized,
    );
    expect(
      mapAssistantFailure(
        _error(403, {'code': ApiErrorCodes.assistantLinkForbidden}),
      ),
      AssistantFailure.unauthorized,
    );
    expect(
      mapAssistantFailure(
        _error(400, {'code': ApiErrorCodes.validationFailed}),
      ),
      AssistantFailure.invalidPersonalData,
    );
    expect(
      mapAssistantFailure(
        _error(400, {'code': ApiErrorCodes.userEmailPlusNotAllowed}),
      ),
      AssistantFailure.invalidPersonalData,
    );
  });

  test('does not infer failures from free text or status without code', () {
    expect(
      mapAssistantFailure(_error(409, {'detail': 'convite expired already'})),
      AssistantFailure.unexpected,
    );
    expect(mapAssistantFailure(_error(401)), AssistantFailure.unexpected);
    expect(mapAssistantFailure(_error(404)), AssistantFailure.unexpected);
    expect(mapAssistantFailure(_error(400)), AssistantFailure.unexpected);
  });

  test('maps unknown code to unexpected and missing response to network', () {
    expect(mapAssistantFailure(_error(null)), AssistantFailure.network);
    expect(
      mapAssistantFailure(_error(404, {'code': 'unknown.code'})),
      AssistantFailure.unexpected,
    );
  });
}
