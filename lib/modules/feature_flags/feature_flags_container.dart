import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/core/session/composite_session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/feature_flags/data/datasources/feature_flag_remote_datasource.dart';
import 'package:vanep_mobile/modules/feature_flags/data/repositories/feature_flag_repository_impl.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/repositories/feature_flag_repository.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/usecases/find_feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';

void registerFeatureFlagsDependencies(
  GetIt getIt, {
  required Stream<bool> foregroundChanges,
}) {
  getIt
    ..registerSingleton<FeatureFlagRepository>(
      FeatureFlagRepositoryImpl(
        remote: FeatureFlagRemoteDataSource(
          dio: getIt<Dio>(instanceName: authenticatedDioName),
          environment: getIt<Environment>(),
        ),
      ),
    )
    ..registerFactory<FindFeatureFlags>(
      () => FindFeatureFlags(getIt<FeatureFlagRepository>()),
    )
    ..registerSingleton<FeatureFlagsCubit>(
      FeatureFlagsCubit(
        findFeatureFlags: getIt<FindFeatureFlags>(),
        foregroundChanges: foregroundChanges,
      ),
    );
  getIt<CompositeSessionLifecycleObserver>().add(getIt<FeatureFlagsCubit>());
}
