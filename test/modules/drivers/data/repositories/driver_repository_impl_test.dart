import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/drivers/data/repositories/driver_repository_impl.dart';
import 'package:vanep_mobile/modules/drivers/domain/failures/driver_failure.dart';
import 'package:vanep_mobile/modules/drivers/domain/value_objects/driver_rating_list_page.dart';

import '../drivers_data_mocks.dart';
import '../../drivers_fixtures.dart';

void main() {
  late MockDriverRemoteDataSource remote;
  late DriverRepositoryImpl repository;

  setUp(() {
    remote = MockDriverRemoteDataSource();
    repository = DriverRepositoryImpl(remote: remote);
  });

  test('returns Ok with drivers on success', () async {
    when(() => remote.fetchRecentDrivers(limit: any(named: 'limit')))
        .thenAnswer((_) async => testRecentDrivers);

    final result = await repository.fetchRecentDrivers(limit: 3);

    expect(result, isA<Ok<DriverFailure, dynamic>>());
    expect(result.valueOrNull, hasLength(2));
  });

  test('maps DioException to NetworkDriverFailure', () async {
    when(() => remote.fetchRecentDrivers(limit: any(named: 'limit'))).thenThrow(
      DioException(requestOptions: RequestOptions(), message: 'boom'),
    );

    final result = await repository.fetchRecentDrivers(limit: 3);

    expect(result.errorOrNull, isA<NetworkDriverFailure>());
  });

  test('maps unexpected errors to UnexpectedDriverFailure', () async {
    when(() => remote.fetchRecentDrivers(limit: any(named: 'limit')))
        .thenThrow(StateError('unexpected'));

    final result = await repository.fetchRecentDrivers(limit: 3);

    expect(result.errorOrNull, isA<UnexpectedDriverFailure>());
  });

  group('findProfile', () {
    DioException statusError(int? status, [Object? data]) => DioException(
      requestOptions: RequestOptions(),
      response: status == null
          ? null
          : Response<Object?>(
              requestOptions: RequestOptions(),
              statusCode: status,
              data: data,
            ),
    );

    test('returns the profile on success', () async {
      when(() => remote.fetchProfile('driver-1'))
          .thenAnswer((_) async => testDriverProfile);

      final result = await repository.findProfile('driver-1');

      expect(result.valueOrNull, testDriverProfile);
    });

    test('maps driver.not_found code to NotFoundDriverFailure', () async {
      when(() => remote.fetchProfile('driver-1'))
          .thenThrow(statusError(404, {'code': 'driver.not_found'}));

      final result = await repository.findProfile('driver-1');

      expect(result.errorOrNull, const NotFoundDriverFailure());
    });

    test('maps a request without response to NetworkDriverFailure', () async {
      when(() => remote.fetchProfile('driver-1')).thenThrow(statusError(null));

      final result = await repository.findProfile('driver-1');

      expect(result.errorOrNull, isA<NetworkDriverFailure>());
    });

    test(
      'maps unknown code to UnexpectedDriverFailure carrying detail',
      () async {
        when(() => remote.fetchProfile('driver-1')).thenThrow(
          statusError(404, {'code': 'unknown.code', 'detail': 'Detalhes.'}),
        );

        final result = await repository.findProfile('driver-1');

        expect(result.errorOrNull, const UnexpectedDriverFailure('Detalhes.'));
      },
    );
  });

  group('listRatings', () {
    test('returns the page the datasource read', () async {
      final page = DriverRatingListPage(
        items: [ratingOf('Ana L.')],
        isLast: true,
      );
      when(() => remote.fetchRatings('driver-1', page: 0))
          .thenAnswer((_) async => page);

      final result = await repository.listRatings('driver-1', page: 0);

      expect(result.valueOrNull, page);
    });

    test('maps a request error to a driver failure', () async {
      when(() => remote.fetchRatings('driver-1', page: 1)).thenThrow(
        DioException(requestOptions: RequestOptions(), message: 'boom'),
      );

      final result = await repository.listRatings('driver-1', page: 1);

      expect(result.errorOrNull, isA<NetworkDriverFailure>());
    });

    test('maps an unreadable page to an unexpected failure', () async {
      when(() => remote.fetchRatings('driver-1', page: 0))
          .thenThrow(const FormatException('Unreadable page.'));

      final result = await repository.listRatings('driver-1', page: 0);

      expect(result.errorOrNull, isA<UnexpectedDriverFailure>());
    });
  });
}
