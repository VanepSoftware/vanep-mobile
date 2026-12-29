import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/feature_flags/data/datasources/feature_flag_remote_datasource.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/repositories/feature_flag_repository.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';

class MockDio extends Mock implements Dio {}

class MockFeatureFlagRemoteDataSource extends Mock
    implements FeatureFlagRemoteDataSource {}

class MockFeatureFlagRepository extends Mock implements FeatureFlagRepository {}

class MockFeatureFlagsCubit extends MockCubit<FeatureFlags>
    implements FeatureFlagsCubit {}

const testFlagsEnvironment = Environment(
  authBaseUrl: 'http://10.0.2.2:8080',
  oauthClientId: 'vanep-mobile',
);

const newChecklist = FeatureFlag('NEW_CHECKLIST');

const sharedRoute = FeatureFlag('SHARED_ROUTE');

const newChecklistOn = FeatureFlags({'NEW_CHECKLIST'});

const flagsJson = <String, Object?>{
  'flags': {'NEW_CHECKLIST': true, 'SHARED_ROUTE': false},
};

DioException flagsDioFailure(int? status) {
  final requestOptions = RequestOptions(path: '/api/feature-flags');
  return DioException(
    requestOptions: requestOptions,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: requestOptions, statusCode: status),
  );
}
