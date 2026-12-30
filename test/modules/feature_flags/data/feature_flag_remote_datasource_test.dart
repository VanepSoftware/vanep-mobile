import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/feature_flags/data/datasources/feature_flag_remote_datasource.dart';
import 'package:vanep_mobile/modules/feature_flags/data/dtos/feature_flags_dto.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';

import '../feature_flags_mocks.dart';

void main() {
  late MockDio dio;
  late FeatureFlagRemoteDataSource remote;

  void answerWith(Map<String, dynamic>? data) {
    when(() => dio.get<Map<String, dynamic>>(any())).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: data,
      ),
    );
  }

  setUp(() {
    dio = MockDio();
    remote = FeatureFlagRemoteDataSource(
      dio: dio,
      environment: testFlagsEnvironment,
    );
  });

  test('reads the enabled flags from the API', () async {
    answerWith(Map<String, dynamic>.of(flagsJson));

    expect(await remote.findFeatureFlags(), newChecklistOn);
    verify(
      () => dio.get<Map<String, dynamic>>(
        'http://10.0.2.2:8080/api/feature-flags',
      ),
    ).called(1);
  });

  test('an empty body is a format failure', () {
    answerWith(null);

    expect(remote.findFeatureFlags(), throwsFormatException);
  });

  test('flags in another format are a type failure', () {
    answerWith({'flags': <Object?>[]});

    expect(remote.findFeatureFlags(), throwsA(isA<TypeError>()));
  });

  test('a missing map or a value other than true is off', () {
    expect(featureFlagsFromJson(const {}), FeatureFlags.allOff);
    expect(
      featureFlagsFromJson(const {
        'flags': {'NEW_CHECKLIST': 'true', 'SHARED_ROUTE': null},
      }),
      FeatureFlags.allOff,
    );
  });
}
