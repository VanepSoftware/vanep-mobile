import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/network/problem_detail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

NegotiationFailure negotiationFailureFrom(DioException exception) {
  final status = exception.response?.statusCode;
  final body = exception.response?.data;
  final detail = readProblemDetail(body);
  final code = readProblemCode(body);
  return switch (status) {
    null => const NegotiationNetworkFailure(),
    404 => const NegotiationNotFoundFailure(),
    409 => NegotiationConflictFailure(detail: detail, code: code),
    422 => NegotiationRejectedFailure(
      detail: detail,
      code: code,
      failedCredentials: readFailedCredentials(body),
    ),
    400 => NegotiationInvalidFailure(code: code),
    _ => const NegotiationUnexpectedFailure(),
  };
}

List<DocumentType> readFailedCredentials(Object? body) {
  final raw = body is Map ? body['failedCredentials'] : null;
  final entries = raw is List ? raw : const <Object?>[];
  return [for (final entry in entries) ?DocumentType.fromRequirementApi(entry)];
}

Future<Result<NegotiationFailure, T>> guardNegotiationCall<T>(
  Future<T> Function() call,
) async {
  try {
    return Ok(await call());
  } on DioException catch (exception) {
    return Err(negotiationFailureFrom(exception));
  } on FormatException {
    return const Err(NegotiationUnexpectedFailure());
  }
}
