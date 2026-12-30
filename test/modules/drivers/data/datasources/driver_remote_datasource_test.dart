import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/drivers/data/datasources/driver_remote_datasource.dart';

import '../drivers_data_mocks.dart';
import '../../drivers_fixtures.dart';

Response<Map<String, dynamic>> _ok(Map<String, dynamic> body) =>
    Response<Map<String, dynamic>>(
      requestOptions: RequestOptions(),
      statusCode: 200,
      data: body,
    );

void main() {
  late MockDio dio;
  late DriverRemoteDataSource remote;

  setUp(() {
    dio = MockDio();
    remote = DriverRemoteDataSource(dio: dio, environment: testEnvironment);
  });

  test(
    'fetchRecentDrivers requests the recommended page and parses content',
    () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _ok(driversPageJson([carlosJson])));

      final drivers = await remote.fetchRecentDrivers(limit: 3);

      expect(drivers, hasLength(1));
      expect(drivers.first.name, 'Carlos Souza');

      final query =
          verify(
                () => dio.get<Map<String, dynamic>>(
                  testEnvironment.driversRecommendedEndpoint,
                  queryParameters: captureAny(named: 'queryParameters'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(query['size'], 3);
      expect(query.containsKey('sort'), isFalse);
    },
  );

  test(
    'fetchRecentDrivers returns empty list when content is absent',
    () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _ok({'totalElements': 0}));

      final drivers = await remote.fetchRecentDrivers(limit: 3);

      expect(drivers, isEmpty);
    },
  );

  test('fetchProfile reads the public profile of the chosen driver', () async {
    when(
      () => dio.get<Map<String, dynamic>>(any()),
    ).thenAnswer((_) async => _ok(Map<String, dynamic>.of(carlosProfileJson)));

    final profile = await remote.fetchProfile('driver-1');

    expect(profile.name, 'Carlos Souza');
    expect(profile.vehicles.single.model, 'Sprinter');
    verify(
      () => dio.get<Map<String, dynamic>>(
        'http://10.0.2.2:8080/api/drivers/driver-1/profile',
      ),
    ).called(1);
  });

  test('fetchRatings asks one page of the driver ratings', () async {
    when(
      () => dio.get<Map<String, dynamic>>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _ok(
        ratingsPageJson([
          ratingJson('Carla D.', comment: 'Pontual.'),
          ratingJson('Bruno C.'),
        ], last: false),
      ),
    );

    final page = await remote.fetchRatings('driver-1', page: 2);

    expect(page.isLast, isFalse);
    expect(page.items.map((item) => item.authorName), ['Carla D.', 'Bruno C.']);
    expect(page.items.first.comment, 'Pontual.');
    verify(
      () => dio.get<Map<String, dynamic>>(
        'http://10.0.2.2:8080/api/drivers/driver-1/ratings',
        queryParameters: {'page': 2, 'size': driverRatingsPageSize},
      ),
    ).called(1);
  });

  test('fetchRatings refuses a page without its end flag', () async {
    when(
      () => dio.get<Map<String, dynamic>>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => _ok({'content': <Object?>[]}));

    expect(
      () => remote.fetchRatings('driver-1', page: 0),
      throwsA(isA<FormatException>()),
    );
  });
}
