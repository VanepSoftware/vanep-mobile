import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/failures/feature_flag_failure.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/repositories/feature_flag_repository.dart';

class FindFeatureFlags {
  const FindFeatureFlags(this.repository);

  final FeatureFlagRepository repository;

  Future<Result<FeatureFlagFailure, FeatureFlags>> call() {
    return repository.findFeatureFlags();
  }
}
