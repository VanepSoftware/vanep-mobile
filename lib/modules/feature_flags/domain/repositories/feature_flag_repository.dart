import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/failures/feature_flag_failure.dart';

abstract class FeatureFlagRepository {
  Future<Result<FeatureFlagFailure, FeatureFlags>> findFeatureFlags();
}
