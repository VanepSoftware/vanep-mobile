import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/feature_flags/data/dtos/feature_flags_dto.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';

class FeatureFlagRemoteDataSource {
  const FeatureFlagRemoteDataSource({
    required this.dio,
    required this.environment,
  });

  final Dio dio;
  final Environment environment;

  Future<FeatureFlags> findFeatureFlags() async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.featureFlagsEndpoint,
    );
    final payload = response.data;
    if (payload == null) {
      throw const FormatException('Empty feature flags payload.');
    }
    return featureFlagsFromJson(Map<String, Object?>.from(payload));
  }
}
