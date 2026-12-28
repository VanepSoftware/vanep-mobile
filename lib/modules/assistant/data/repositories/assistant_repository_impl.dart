import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/assistant/domain/entities/assistant_van.dart';
import 'package:vanep_mobile/modules/assistant/domain/failures/assistant_failure.dart';
import 'package:vanep_mobile/modules/assistant/domain/repositories/assistant_repository.dart';
import 'package:vanep_mobile/modules/assistant/data/datasources/assistant_remote_datasource.dart';
import 'package:vanep_mobile/modules/assistant/data/mappers/assistant_failure_mapper.dart';

class AssistantRepositoryImpl implements AssistantRepository {
  const AssistantRepositoryImpl({required this.remote});

  final AssistantRemoteDataSource remote;

  @override
  Future<Result<AssistantFailure, List<AssistantVan>>> getLinkedVans() {
    return guardAssistantCall(remote.fetchLinkedVans);
  }

  @override
  Future<Result<AssistantFailure, void>> acceptInvite(String token) {
    return guardInviteCall(() => remote.acceptInvite(token));
  }

  @override
  Future<Result<AssistantFailure, void>> rejectInvite(String token) {
    return guardInviteCall(() => remote.rejectInvite(token));
  }
}

Future<Result<AssistantFailure, T>> guardInviteCall<T>(
  Future<T> Function() call,
) {
  return guardAssistantCall(call, notFound: AssistantFailure.inviteNotFound);
}

Future<Result<AssistantFailure, T>> guardRouteCall<T>(
  Future<T> Function() call,
) {
  return guardAssistantCall(call, notFound: AssistantFailure.routeUnavailable);
}

Future<Result<AssistantFailure, T>> guardAssistantCall<T>(
  Future<T> Function() call, {
  AssistantFailure notFound = AssistantFailure.unexpected,
}) async {
  try {
    return Ok(await call());
  } on DioException catch (exception) {
    return Err(mapAssistantFailure(exception, notFound: notFound));
  } on FormatException {
    return const Err(AssistantFailure.unexpected);
  } catch (_) {
    return const Err(AssistantFailure.unexpected);
  }
}
