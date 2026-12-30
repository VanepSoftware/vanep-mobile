import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_remote_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/repositories/client_vans_repository_impl.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';

import '../fixtures/client_vans_fixture.dart';

class _MockClientVansDataSource extends Mock implements ClientVansDataSource {}

DioException _dioError(int? statusCode, {Object? data}) {
  final options = RequestOptions(path: '/api/client-drivers/me');
  return DioException(
    requestOptions: options,
    response: statusCode == null
        ? null
        : Response<Object?>(
            requestOptions: options,
            statusCode: statusCode,
            data: data,
          ),
  );
}

void main() {
  late _MockClientVansDataSource dataSource;
  late ClientVansRepositoryImpl repository;

  setUp(() {
    dataSource = _MockClientVansDataSource();
    repository = ClientVansRepositoryImpl(dataSource: dataSource);
  });

  test('returns vans from remote datasource', () async {
    when(dataSource.fetchMyVans).thenAnswer((_) async => [testClientVan]);

    final result = await repository.findMyVans();

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, [testClientVan]);
  });

  test('returns empty list without falling back to mocked data', () async {
    when(dataSource.fetchMyVans).thenAnswer((_) async => const []);

    final result = await repository.findMyVans();

    expect(result.isOk, isTrue);
    expect(result.valueOrNull, isEmpty);
  });

  test(
    'maps auth.forbidden and auth.unauthenticated to unauthenticated failure',
    () async {
      when(dataSource.fetchMyVans)
          .thenThrow(_dioError(403, data: const {'code': 'auth.forbidden'}));

      final result = await repository.findMyVans();

      expect(result.errorOrNull, ClientVansFailure.unauthenticated);
    },
  );

  test(
    'maps dio without response to network and unknown code to unexpected',
    () async {
      when(dataSource.fetchMyVans).thenThrow(_dioError(null));
      expect(
        (await repository.findMyVans()).errorOrNull,
        ClientVansFailure.network,
      );

      when(dataSource.fetchMyVans)
          .thenThrow(_dioError(403, data: const {'code': 'unknown.code'}));
      expect(
        (await repository.findMyVans()).errorOrNull,
        ClientVansFailure.unexpected,
      );
    },
  );

  test('maps unexpected errors to unexpected failure', () async {
    when(dataSource.fetchMyVans).thenThrow(const FormatException('bad'));

    final result = await repository.findMyVans();

    expect(result.errorOrNull, ClientVansFailure.unexpected);
  });

  for (final (failure, expected) in [
    (ContractFailure.network, ClientVansFailure.network),
    (ContractFailure.notFound, ClientVansFailure.network),
    (ContractFailure.forbidden, ClientVansFailure.unauthenticated),
    (ContractFailure.unexpected, ClientVansFailure.unexpected),
  ]) {
    test(
      'contracts that cannot be read ($failure) fail as $expected',
      () async {
        when(dataSource.fetchMyVans)
            .thenThrow(ContractsOfLinkUnavailable(failure));

        expect((await repository.findMyVans()).errorOrNull, expected);
      },
    );
  }

  group('findContractCredentials', () {
    test('returns the credentials from the datasource', () async {
      when(() => dataSource.fetchContractCredentials('ctr-1'))
          .thenAnswer((_) async => testContractCredentials);

      final result = await repository.findContractCredentials('ctr-1');

      expect(result.valueOrNull, testContractCredentials);
    });

    test('maps a dropped connection to network', () async {
      when(() => dataSource.fetchContractCredentials('ctr-1'))
          .thenThrow(_dioError(null));

      final result = await repository.findContractCredentials('ctr-1');

      expect(result.errorOrNull, ClientVansFailure.network);
    });
  });
}
