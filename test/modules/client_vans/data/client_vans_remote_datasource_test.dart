import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contracts_of_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../contracts/contracts_fixtures.dart';

class _MockDio extends Mock implements Dio {}

class _MockFindContractsOfLink extends Mock implements FindContractsOfLink {}

const _testEnv = Environment(
  authBaseUrl: 'https://api.example.com',
  oauthClientId: 'test-client',
);

Response<T> _ok<T>(String path, T data) {
  return Response<T>(
    requestOptions: RequestOptions(path: path),
    statusCode: 200,
    data: data,
  );
}

DioException _failed(String path, {int? statusCode}) {
  final options = RequestOptions(path: path);
  return DioException(
    requestOptions: options,
    response: statusCode == null
        ? null
        : Response<Object?>(requestOptions: options, statusCode: statusCode),
  );
}

Map<String, dynamic> _link(String name, {String status = 'ACTIVE'}) => {
  'token': 'link-$name',
  'driverToken': 'drv-$name',
  'driverName': 'Driver $name',
  'status': status,
};

Map<String, dynamic> _request(String name, {String status = 'OPEN'}) => {
  'token': 'req-$name',
  'clientDriverToken': 'link-$name',
  'driverToken': 'drv-$name',
  'status': status,
};

void main() {
  late _MockDio dio;
  late _MockFindContractsOfLink findContractsOfLink;
  late ClientVansRemoteDataSource dataSource;

  setUp(() {
    dio = _MockDio();
    findContractsOfLink = _MockFindContractsOfLink();
    dataSource = ClientVansRemoteDataSource(
      dio: dio,
      environment: _testEnv,
      findContractsOfLink: findContractsOfLink,
      clock: () => DateTime(2026, 10, 7),
    );
  });

  void answerLinks(List<Map<String, dynamic>> links) {
    when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
        .thenAnswer((_) async => _ok(_testEnv.clientDriversMeEndpoint, links));
  }

  void answerContracts(String name, List<Contract> contracts) {
    when(() => findContractsOfLink('link-$name'))
        .thenAnswer((_) async => Ok(contracts));
  }

  Future<Response<Map<String, dynamic>>> requestNegotiations() =>
      dio.get<Map<String, dynamic>>(
        _testEnv.clientServiceRequestsEndpoint,
        queryParameters: {'status': 'OPEN,ANSWERED', 'page': 0, 'size': 50},
      );

  void answerNegotiations(List<Map<String, dynamic>> requests) {
    when(requestNegotiations).thenAnswer(
      (_) async =>
          _ok(_testEnv.clientServiceRequestsEndpoint, {'content': requests}),
    );
  }

  Future<Response<Map<String, dynamic>>> requestProfile(String name) => dio
      .get<Map<String, dynamic>>(_testEnv.driverProfileEndpoint('drv-$name'));

  void answerProfile(String name, [Map<String, dynamic> profile = const {}]) {
    when(() => requestProfile(name)).thenAnswer(
      (_) async => _ok(_testEnv.driverProfileEndpoint('drv-$name'), profile),
    );
  }

  test('no link is no van, and nothing else is asked', () async {
    answerLinks([]);

    expect(await dataSource.fetchMyVans(), isEmpty);
    verifyNever(requestNegotiations);
  });

  test(
    'a van is the link, its contract and the contact of the driver',
    () async {
      final contract = TestContract(vehicle: const TestContractVehicle());
      answerLinks([_link('ana')]);
      answerContracts('ana', [contract]);
      answerProfile('ana', {'phone': '11999990000', 'photo': '/photo.jpg'});

      final van = (await dataSource.fetchMyVans()).single;

      expect(van.token, 'link-ana');
      expect(van.driver.token, 'drv-ana');
      expect(van.driver.name, 'Driver ana');
      expect(van.driver.phone, '11999990000');
      expect(van.driver.photoUrl, '/photo.jpg');
      expect(van.contract, contract);
      expect(van.vehicle, contract.vehicle);
      expect(van.passengers, contract.items);
      expect(van.hasOpenNegotiation, isFalse);
      verifyNever(requestNegotiations);
    },
  );

  test('a link without contract shows only while a quote is open', () async {
    answerLinks([
      _link('active'),
      _link('open', status: 'PENDING'),
      _link('withdrawn', status: 'PENDING'),
    ]);
    answerContracts('active', [TestContract()]);
    answerContracts('open', const []);
    answerContracts('withdrawn', const []);
    answerNegotiations([
      _request('open'),
      _request('withdrawn', status: 'WITHDRAWN'),
    ]);
    answerProfile('active');
    answerProfile('open');

    final vans = await dataSource.fetchMyVans();

    expect(vans.map((van) => van.token), ['link-active', 'link-open']);
    expect(vans.map((van) => van.hasOpenNegotiation), [false, true]);
    verifyNever(() => requestProfile('withdrawn'));
  });

  test('a blocked link has no quote nor closed contract to show', () async {
    answerLinks([
      _link('blocked', status: 'BLOCKED'),
      _link('closed', status: 'BLOCKED'),
    ]);
    answerContracts('blocked', const []);
    answerContracts('closed', [
      TestContract(status: ContractStatus.ended, endsOn: DateTime(2026, 9, 20)),
    ]);

    expect(await dataSource.fetchMyVans(), isEmpty);
    verifyNever(requestNegotiations);
  });

  test('keeps the pending link whose contract waits for signatures', () async {
    answerLinks([_link('ana', status: 'PENDING')]);
    answerContracts('ana', [
      TestContract(status: ContractStatus.awaitingSignatures),
    ]);
    answerProfile('ana');

    expect((await dataSource.fetchMyVans()).map((van) => van.token), [
      'link-ana',
    ]);
  });

  test('a closed contract keeps its van only for a while', () async {
    answerLinks([
      _link('recent', status: 'INACTIVE'),
      _link('old', status: 'INACTIVE'),
      _link('cancelled', status: 'INACTIVE'),
    ]);
    answerContracts('recent', [
      TestContract(status: ContractStatus.ended, endsOn: DateTime(2026, 9, 20)),
    ]);
    answerContracts('old', [
      TestContract(status: ContractStatus.ended, endsOn: DateTime(2026, 6, 20)),
    ]);
    answerContracts('cancelled', [
      TestContract(status: ContractStatus.cancelled),
    ]);
    answerNegotiations([]);
    answerProfile('recent');

    expect((await dataSource.fetchMyVans()).map((van) => van.token), [
      'link-recent',
    ]);
  });

  test('a new quote after a closed contract is an open negotiation', () async {
    answerLinks([_link('ana', status: 'INACTIVE')]);
    answerContracts('ana', [
      TestContract(status: ContractStatus.ended, endsOn: DateTime(2026, 9, 20)),
    ]);
    answerNegotiations([_request('ana', status: 'ANSWERED')]);
    answerProfile('ana');

    expect((await dataSource.fetchMyVans()).single.hasOpenNegotiation, isTrue);
  });

  test('the contracts of every link are asked at the same time', () async {
    answerLinks([_link('ana'), _link('rita')]);
    final pending = Completer<Result<ContractFailure, List<Contract>>>();
    when(() => findContractsOfLink(any())).thenAnswer((_) => pending.future);
    answerProfile('ana');
    answerProfile('rita');

    final vans = dataSource.fetchMyVans();
    await pumpEventQueue();

    verify(() => findContractsOfLink('link-ana')).called(1);
    verify(() => findContractsOfLink('link-rita')).called(1);
    pending.complete(Ok([TestContract()]));
    expect((await vans).map((van) => van.token), ['link-ana', 'link-rita']);
  });

  test('a driver without profile keeps the van without a contact', () async {
    answerLinks([_link('ana')]);
    answerContracts('ana', [TestContract()]);
    when(() => requestProfile('ana')).thenThrow(_failed('/x', statusCode: 404));

    final van = (await dataSource.fetchMyVans()).single;

    expect(van.driver.name, 'Driver ana');
    expect(van.driver.phone, isNull);
    expect(van.driver.photoUrl, isNull);
  });

  test('other failures are not hidden behind partial vans', () async {
    answerLinks([_link('ana')]);
    when(() => findContractsOfLink('link-ana'))
        .thenAnswer((_) async => const Err(ContractFailure.network));

    await expectLater(
      dataSource.fetchMyVans(),
      throwsA(
        isA<ContractsOfLinkUnavailable>().having(
          (error) => error.failure,
          'failure',
          ContractFailure.network,
        ),
      ),
    );

    answerContracts('ana', [TestContract()]);
    when(() => requestProfile('ana')).thenThrow(_failed('/x'));

    await expectLater(dataSource.fetchMyVans(), throwsA(isA<DioException>()));
  });

  test('reads the credentials of a contract from its route', () async {
    final endpoint = _testEnv.contractCredentialsEndpoint('ctr-1');
    expect(
      endpoint,
      'https://api.example.com/api/contracts/ctr-1/school-transport-credentials',
    );
    when(() => dio.get<Map<String, dynamic>>(endpoint)).thenAnswer(
      (_) async => _ok(endpoint, {
        'driverRequirements': [
          {'requirement': 'CRIMINAL_RECORD', 'state': 'VALID'},
        ],
        'vehicleRequirements': <Object>[],
      }),
    );

    final credentials = await dataSource.fetchContractCredentials('ctr-1');

    expect(
      credentials.driverRequirements.single.requirement.apiName,
      'CRIMINAL_RECORD',
    );
  });
}
