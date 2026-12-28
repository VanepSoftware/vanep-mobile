import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/feature_flags/data/datasources/feature_flag_remote_datasource.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/failures/feature_flag_failure.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/repositories/feature_flag_repository.dart';

class FeatureFlagRepositoryImpl implements FeatureFlagRepository {
  const FeatureFlagRepositoryImpl({required this.remote});

  final FeatureFlagRemoteDataSource remote;

  @override
  Future<Result<FeatureFlagFailure, FeatureFlags>> findFeatureFlags() async {
    try {
      return Ok(await remote.findFeatureFlags());
    } on DioException catch (exception) {
      return Err(
        exception.response == null
            ? FeatureFlagFailure.network
            : FeatureFlagFailure.unexpected,
      );
    } on FormatException {
      return const Err(FeatureFlagFailure.unexpected);
    }
  }
}
