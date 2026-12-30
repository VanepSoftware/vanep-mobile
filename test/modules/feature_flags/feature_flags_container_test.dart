import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/core/session/composite_session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/feature_flags/feature_flags_container.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';

import 'feature_flags_mocks.dart';

void main() {
  test('registers the cubit and makes it follow the session', () {
    final observers = CompositeSessionLifecycleObserver();
    final getIt = GetIt.asNewInstance()
      ..registerSingleton<Environment>(testFlagsEnvironment)
      ..registerSingleton<Dio>(Dio(), instanceName: authenticatedDioName)
      ..registerSingleton<CompositeSessionLifecycleObserver>(observers);

    registerFeatureFlagsDependencies(
      getIt,
      foregroundChanges: const Stream.empty(),
    );

    expect(observers.observers, [getIt<FeatureFlagsCubit>()]);
  });
}
