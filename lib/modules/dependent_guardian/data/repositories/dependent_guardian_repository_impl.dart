import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/datasources/dependent_guardian_remote_datasource.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';

class DependentGuardianRepositoryImpl implements DependentGuardianRepository {
  DependentGuardianRepositoryImpl({required this.remote});

  final DependentGuardianRemoteDataSource remote;

  @override
  Future<Result<GuardianFailure, DependentGuardian?>> findGuardian(
    String dependentToken,
  ) async {
    try {
      return Ok(await remote.fetchGuardian(dependentToken));
    } on DioException catch (error) {
      final problem = ApiProblem.fromDioException(error);
      if (problem.matchesCode(ApiErrorCodes.dependentGuardianNotFound)) {
        return const Ok(null);
      }
      return Err(guardianFailureFrom(error));
    }
  }

  @override
  Future<Result<GuardianFailure, DependentGuardian>> invite({
    required String dependentToken,
    required GuardianPermissions permissions,
  }) => guardCall(
    () =>
        remote.invite(dependentToken: dependentToken, permissions: permissions),
  );

  @override
  Future<Result<GuardianFailure, DependentGuardian>> approve(
    String dependentToken,
  ) => guardCall(() => remote.approve(dependentToken));

  @override
  Future<Result<GuardianFailure, DependentGuardian>> updatePermissions({
    required String dependentToken,
    required GuardianPermissions permissions,
  }) => guardCall(
    () => remote.updatePermissions(
      dependentToken: dependentToken,
      permissions: permissions,
    ),
  );

  @override
  Future<Result<GuardianFailure, void>> remove(String dependentToken) =>
      guardCall(() => remote.remove(dependentToken));

  @override
  Future<Result<GuardianFailure, GuardianInvitePreview>> preview(String code) =>
      guardCall(() => remote.fetchPreview(code));

  @override
  Future<Result<GuardianFailure, void>> accept(String code) =>
      guardCall(() => remote.accept(code));

  @override
  Future<Result<GuardianFailure, List<SharedDependent>>> findShared() =>
      guardCall(remote.fetchShared);

  @override
  Future<Result<GuardianFailure, GuardianContract?>> findContract(
    String dependentToken,
  ) async {
    try {
      return Ok(await remote.fetchContract(dependentToken));
    } on DioException catch (error) {
      final problem = ApiProblem.fromDioException(error);
      if (problem.matchesCode(ApiErrorCodes.dependentContractNotFound)) {
        return const Ok(null);
      }
      return Err(guardianFailureFrom(error));
    }
  }

  @override
  Future<Result<GuardianFailure, void>> leave(String dependentToken) =>
      guardCall(() => remote.leave(dependentToken));
}

Future<Result<GuardianFailure, T>> guardCall<T>(
  Future<T> Function() call,
) async {
  try {
    return Ok(await call());
  } on DioException catch (error) {
    return Err(guardianFailureFrom(error));
  }
}

GuardianFailure guardianFailureFrom(DioException error) {
  final problem = ApiProblem.fromDioException(error);
  if (problem.isNetworkFailure) {
    return const GuardianFailure(GuardianFailureKind.network);
  }
  final detail = problem.detailText.trim();
  final status = problem.status ?? 500;
  if (status >= 400 && status < 500 && detail.isNotEmpty) {
    return GuardianFailure(GuardianFailureKind.rejected, detail: detail);
  }
  return const GuardianFailure(GuardianFailureKind.unexpected);
}
