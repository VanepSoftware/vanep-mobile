import 'package:dio/dio.dart';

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

FamilyInviteFailure familyInviteFailureFrom(DioException error) {
  return switch (error.response?.statusCode) {
    404 => FamilyInviteFailure.notFound,
    409 => FamilyInviteFailure.conflict,
    _ => FamilyInviteFailure.network,
  };
}
