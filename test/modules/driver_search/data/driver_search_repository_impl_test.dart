import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/driver_search/data/datasources/driver_search_remote_datasource.dart';
import 'package:vanep_mobile/modules/driver_search/data/repositories/driver_search_repository_impl.dart';
import 'package:vanep_mobile/modules/driver_search/domain/failures/driver_search_failure.dart';

class MockDriverSearchRemoteDataSource extends Mock
    implements DriverSearchRemoteDataSource {}

DioException dioFailure(int? statusCode, [Object? data]) {
  return DioException(
    requestOptions: RequestOptions(),
    response: statusCode == null
        ? null
        : Response<dynamic>(
            statusCode: statusCode,
            requestOptions: RequestOptions(),
            data: data,
          ),
  );
}

const rankedPage = <String, dynamic>{
  'last': true,
  'content': [
    {'token': 'driver-qnl5', 'name': 'Mais específico'},
    {'token': 'driver-taguatinga', 'name': 'Intermediário'},
    {'token': 'driver-cidade', 'name': 'Cidade inteira'},
  ],
};

void main() {
  late MockDriverSearchRemoteDataSource remote;
  late DriverSearchRepositoryImpl repository;

  setUp(() {
    remote = MockDriverSearchRemoteDataSource();
    repository = DriverSearchRepositoryImpl(remote: remote);
  });

  test('preserves the order returned by the API', () async {
    when(() => remote.searchByPlace(any(), any()))
        .thenAnswer((_) async => readSearchPage(rankedPage));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.valueOrNull?.drivers.map((driver) => driver.token).toList(), [
      'driver-qnl5',
      'driver-taguatinga',
      'driver-cidade',
    ]);
  });

  test('reports whether there are more pages to load', () {
    expect(
      readSearchPage(const {'content': <Object?>[], 'last': false}).isLast,
      isFalse,
    );
    expect(
      readSearchPage(const {'content': <Object?>[], 'last': true}).isLast,
      isTrue,
    );
  });

  test('an empty page is an empty result, not a failure', () async {
    when(
      () => remote.searchByPlace(any(), any()),
    ).thenAnswer((_) async => readSearchPage(const {'content': <Object?>[]}));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.isOk, isTrue);
    expect(result.valueOrNull?.drivers, isEmpty);
  });

  test('a rejected place is distinct from a rate limit', () async {
    when(() => remote.searchByPlace(any(), any()))
        .thenThrow(dioFailure(400, {'code': 'location.place.not_resolvable'}));

    final result = await repository.searchByPlace('lixo', null);

    expect(result.errorOrNull, DriverSearchFailure.placeNotResolved);
  });

  test('a rate limit has its own failure', () async {
    when(() => remote.searchByPlace(any(), any()))
        .thenThrow(dioFailure(429, {'code': 'location.place.rate_limited'}));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.rateLimited);
  });

  test('no response is a network failure', () async {
    when(() => remote.searchByPlace(any(), any())).thenThrow(dioFailure(null));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.network);
  });

  test('any other status is unexpected', () async {
    when(() => remote.searchByPlace(any(), any())).thenThrow(dioFailure(500));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.unexpected);
  });

  test('maps every driver field the API returns', () {
    final drivers = readSearchPage(const {
      'content': [
        {
          'token': 'driver-1',
          'name': 'Fabio',
          'photo': 'photo.png',
          'rating': 4.5,
          'experienceYears': 8,
          'available': true,
        },
      ],
    });

    final driver = drivers.drivers.single;
    expect(driver.name, 'Fabio');
    expect(driver.photoUrl, 'photo.png');
    expect(driver.rating, 4.5);
    expect(driver.experienceYears, 8);
    expect(driver.available, isTrue);
  });

  test('the entity has no residential address field', () {
    final drivers = readSearchPage(const {
      'content': [
        {
          'token': 'driver-1',
          'name': 'Fabio',
          'street': 'Rua X',
          'zipCode': '70000000',
        },
      ],
    });

    expect(drivers.drivers.single.props, isNot(contains('Rua X')));
    expect(drivers.drivers.single.props, isNot(contains('70000000')));
  });

  test('400 with the unmatched city code is cityUnmatched', () async {
    when(() => remote.searchByPlace(any(), any()))
        .thenThrow(dioFailure(400, {'code': 'location.city.unmatched'}));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.cityUnmatched);
  });

  test(
    'detail text without city unmatched code is not matched as cityUnmatched',
    () async {
      for (final detail in [
        'Este nome de cidade não corresponde a um município brasileiro.',
        'This city name does not match a Brazilian municipality.',
      ]) {
        when(() => remote.searchByPlace(any(), any()))
            .thenThrow(dioFailure(400, {'detail': detail}));

        final result = await repository.searchByPlace('place-qnl5', null);

        expect(result.errorOrNull, DriverSearchFailure.unexpected);
      }
    },
  );

  test('maps unknown code to unexpected', () async {
    when(() => remote.searchByPlace(any(), any()))
        .thenThrow(dioFailure(400, {'code': 'unknown.code'}));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.unexpected);
  });

  test('maps rate limit code regardless of HTTP status', () async {
    when(() => remote.searchByPlace(any(), any()))
        .thenThrow(dioFailure(429, {'code': 'location.place.rate_limited'}));

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.rateLimited);
  });

  test('any other 400 with location code is placeNotResolved', () async {
    when(() => remote.searchByPlace(any(), any())).thenThrow(
      dioFailure(400, {
        'code': 'location.place.not_found',
        'detail': 'Endereço não encontrado.',
      }),
    );

    final result = await repository.searchByPlace('place-qnl5', null);

    expect(result.errorOrNull, DriverSearchFailure.placeNotResolved);
  });

  test('fetchRecommended delegates to remote and returns ok', () async {
    when(() => remote.fetchRecommended(page: any(named: 'page')))
        .thenAnswer((_) async => readSearchPage(rankedPage));

    final result = await repository.fetchRecommended(page: 0);

    expect(result.isOk, isTrue);
    expect(result.valueOrNull?.drivers.length, 3);
  });

  test('fetchRecommended maps dio failure to DriverSearchFailure', () async {
    when(() => remote.fetchRecommended(page: any(named: 'page')))
        .thenThrow(dioFailure(null));

    final result = await repository.fetchRecommended(page: 0);

    expect(result.errorOrNull, DriverSearchFailure.network);
  });
}
