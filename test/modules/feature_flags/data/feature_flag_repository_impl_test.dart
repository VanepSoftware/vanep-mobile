import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/feature_flags/data/repositories/feature_flag_repository_impl.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/failures/feature_flag_failure.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/usecases/find_feature_flags.dart';

import '../feature_flags_mocks.dart';

void main() {
  late MockFeatureFlagRemoteDataSource remote;
  late FindFeatureFlags findFeatureFlags;

  setUp(() {
    remote = MockFeatureFlagRemoteDataSource();
    findFeatureFlags = FindFeatureFlags(
      FeatureFlagRepositoryImpl(remote: remote),
    );
  });

  test('returns the flags', () async {
    when(remote.findFeatureFlags).thenAnswer((_) async => newChecklistOn);

    expect(
      await findFeatureFlags(),
      const Ok<FeatureFlagFailure, FeatureFlags>(newChecklistOn),
    );
  });

  for (final (error, failure) in [
    (flagsDioFailure(null), FeatureFlagFailure.network),
    (flagsDioFailure(500), FeatureFlagFailure.unexpected),
    (const FormatException(), FeatureFlagFailure.unexpected),
    (TypeError(), FeatureFlagFailure.unexpected),
  ]) {
    test('maps $error to $failure', () async {
      when(remote.findFeatureFlags).thenThrow(error);

      expect(
        await findFeatureFlags(),
        Err<FeatureFlagFailure, FeatureFlags>(failure),
      );
    });
  }
}
