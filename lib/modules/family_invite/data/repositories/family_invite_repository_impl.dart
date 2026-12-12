import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/family_invite/data/datasources/family_invite_remote_datasource.dart';
import 'package:vanep_mobile/modules/family_invite/domain/entities/family_invite_preview.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';

class FamilyInviteRepositoryImpl implements FamilyInviteRepository {
  FamilyInviteRepositoryImpl({required this.remote});

  final FamilyInviteRemoteDataSource remote;

  @override
  Future<Result<FamilyInviteFailure, FamilyInvitePreview>> preview(
    String code,
  ) async {
    try {
      return Ok(await remote.fetchPreview(code));
    } on DioException catch (error) {
      return Err(familyInviteFailureFrom(error));
    }
  }

  @override
  Future<Result<FamilyInviteFailure, void>> accept({
    required String code,
    required String dependentToken,
  }) async {
    try {
      await remote.accept(code: code, dependentToken: dependentToken);
      return const Ok(null);
    } on DioException catch (error) {
      return Err(familyInviteFailureFrom(error));
    }
  }
}

const Map<String, FamilyInviteFailure> _familyInviteFailuresByCode = {
  ApiErrorCodes.familyInviteNotFound: FamilyInviteFailure.notFound,
  ApiErrorCodes.familyInviteAlreadyLinked: FamilyInviteFailure.conflict,
  ApiErrorCodes.familyInviteLinkBlocked: FamilyInviteFailure.conflict,
  ApiErrorCodes.familyInviteConcurrentRequest: FamilyInviteFailure.conflict,
};

FamilyInviteFailure familyInviteFailureFrom(DioException error) {
  final problem = ApiProblem.fromDioException(error);
  if (problem.isNetworkFailure) return FamilyInviteFailure.network;
  return _familyInviteFailuresByCode[problem.code] ??
      FamilyInviteFailure.unexpected;
}
