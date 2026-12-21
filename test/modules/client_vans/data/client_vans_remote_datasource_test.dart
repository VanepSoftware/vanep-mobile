import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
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
    );
  });

  test('hides PENDING links whose proposal or request was cancelled', () async {
    when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
        .thenAnswer(
          (_) async => _ok(_testEnv.clientDriversMeEndpoint, [
            {
              'token': 'link-active',
              'driverToken': 'drv-active',
              'driverName': 'Carlos Active',
              'status': 'ACTIVE',
            },
            {
              'token': 'link-open',
              'driverToken': 'drv-open',
              'driverName': 'Maria Open',
              'status': 'PENDING',
            },
            {
              'token': 'link-cancelled',
              'driverToken': 'drv-cancelled',
              'driverName': 'Pedro Cancelled',
              'status': 'PENDING',
            },
          ]),
        );

    when(
      () => dio.get<Map<String, dynamic>>(
        _testEnv.clientServiceRequestsEndpoint,
        queryParameters: {'status': 'OPEN,ANSWERED', 'page': 0, 'size': 50},
      ),
    ).thenAnswer(
      (_) async => _ok(_testEnv.clientServiceRequestsEndpoint, {
        'content': [
          {
            'token': 'req-open',
            'clientDriverToken': 'link-open',
            'driverToken': 'drv-open',
            'status': 'OPEN',
          },
          {
            'token': 'req-cancelled',
            'clientDriverToken': 'link-cancelled',
            'driverToken': 'drv-cancelled',
            'status': 'WITHDRAWN',
          },
        ],
      }),
    );

    for (final linkToken in ['link-active', 'link-open', 'link-cancelled']) {
      when(() => findContractsOfLink(linkToken))
          .thenAnswer((_) async => const Ok(<Contract>[]));
    }

    for (final drvToken in ['drv-active', 'drv-open']) {
      when(
        () => dio.get<Map<String, dynamic>>(
          _testEnv.driverProfileEndpoint(drvToken),
        ),
      ).thenAnswer(
        (_) async => _ok(_testEnv.driverProfileEndpoint(drvToken), {
          'phone': '11999990000',
          'rating': 4.8,
          'vehicles': [],
        }),
      );
    }

    final vans = await dataSource.fetchMyVans();

    expect(vans.map((v) => v.token), ['link-active', 'link-open']);
    verifyNever(
      () => dio.get<Map<String, dynamic>>(
        _testEnv.driverProfileEndpoint('drv-cancelled'),
      ),
    );
  });

  test('keeps PENDING link when it has an in-progress contract', () async {
    when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
        .thenAnswer(
          (_) async => _ok(_testEnv.clientDriversMeEndpoint, [
            {
              'token': 'link-contract',
              'driverToken': 'drv-contract',
              'driverName': 'Ana Contract',
              'status': 'PENDING',
            },
          ]),
        );

    when(
      () => dio.get<Map<String, dynamic>>(
        _testEnv.clientServiceRequestsEndpoint,
        queryParameters: {'status': 'OPEN,ANSWERED', 'page': 0, 'size': 50},
      ),
    ).thenAnswer(
      (_) async =>
          _ok(_testEnv.clientServiceRequestsEndpoint, {'content': <Object?>[]}),
    );

    when(() => findContractsOfLink('link-contract')).thenAnswer(
      (_) async => Ok([
        TestContract(token: 'ctr-1', status: ContractStatus.awaitingSignatures),
      ]),
    );

    when(
      () => dio.get<Map<String, dynamic>>(
        _testEnv.driverProfileEndpoint('drv-contract'),
      ),
    ).thenAnswer(
      (_) async =>
          _ok(_testEnv.driverProfileEndpoint('drv-contract'), {'vehicles': []}),
    );

    final vans = await dataSource.fetchMyVans();

    expect(vans.map((v) => v.token), ['link-contract']);
  });

  test('excludes INACTIVE link with no active contract', () async {
    when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
        .thenAnswer(
          (_) async => _ok(_testEnv.clientDriversMeEndpoint, [
            {
              'token': 'link-inactive',
              'driverToken': 'drv-inactive',
              'driverName': 'Old Driver',
              'status': 'INACTIVE',
            },
          ]),
        );

    when(() => findContractsOfLink('link-inactive')).thenAnswer(
      (_) async => Ok([
        TestContract(token: 'ctr-old', status: ContractStatus.cancelled),
      ]),
    );

    final vans = await dataSource.fetchMyVans();

    expect(vans, isEmpty);
  });

  test(
    'builds each student from the contract items and leaves the vehicle null',
    () async {
      when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
          .thenAnswer(
            (_) async => _ok(_testEnv.clientDriversMeEndpoint, [
              {
                'token': 'link-1',
                'driverToken': 'drv-1',
                'driverName': 'Carlos',
                'status': 'ACTIVE',
              },
            ]),
          );
      when(() => findContractsOfLink('link-1')).thenAnswer(
        (_) async => Ok([
          TestContract(
            items: const [
              TestContractItem(
                dependentToken: 'dep-no-slot',
                dependentName: 'Ana',
                schoolName: 'Escola A',
                pickupNumber: null,
              ),
              TestContractItem(
                dependentToken: 'dep-with-slot',
                dependentName: 'Pedro',
                schoolName: 'Escola B',
                slots: [
                  ScheduleSlotDto(
                    weekday: Weekday.monday,
                    leg: RouteLeg.outbound,
                    shift: OperationShift.afternoon,
                    pickupTime: ClockTime(hour: 12, minute: 30),
                  ),
                  ScheduleSlotDto(
                    weekday: Weekday.monday,
                    leg: RouteLeg.homebound,
                    shift: OperationShift.afternoon,
                    pickupTime: ClockTime(hour: 18, minute: 0),
                  ),
                ],
              ),
            ],
          ),
        ]),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          _testEnv.driverProfileEndpoint('drv-1'),
        ),
      ).thenAnswer(
        (_) async => _ok(_testEnv.driverProfileEndpoint('drv-1'), {
          'vehicles': <Object?>[],
        }),
      );

      final van = (await dataSource.fetchMyVans()).single;

      expect(van.vehicle, isNull);
      expect(van.dependents.map((dependent) => dependent.token), [
        'dep-no-slot',
        'dep-with-slot',
      ]);
      expect(van.dependents[0].shift, isNull);
      expect(van.dependents[0].pickupAddress, 'Rua das Flores, Jardins');
      expect(van.dependents[0].pickupTime, isNull);
      expect(van.dependents[1].shift, SchoolShift.afternoon);
      expect(van.dependents[1].pickupAddress, 'Rua das Flores, 123, Jardins');
      expect(van.dependents[1].pickupTime, '12:30');
      expect(van.dependents[1].returnTime, '18:00');
    },
  );

  test('selects in-progress contract by status priority instead of taking first cancelled contract', () async {
    when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
        .thenAnswer(
          (_) async => _ok(_testEnv.clientDriversMeEndpoint, [
            {
              'token': 'link-1',
              'driverToken': 'drv-1',
              'driverName': 'Carlos',
              'status': 'ACTIVE',
            },
          ]),
        );

    when(() => findContractsOfLink('link-1')).thenAnswer(
      (_) async => Ok([
        TestContract(token: 'ctr-cancelled', status: ContractStatus.cancelled),
        TestContract(token: 'ctr-signed', status: ContractStatus.signed),
        TestContract(token: 'ctr-active', status: ContractStatus.active),
      ]),
    );

    when(
      () => dio.get<Map<String, dynamic>>(
        _testEnv.driverProfileEndpoint('drv-1'),
      ),
    ).thenAnswer(
      (_) async => _ok(_testEnv.driverProfileEndpoint('drv-1'), {
        'vehicles': <Object?>[],
      }),
    );

    final vans = await dataSource.fetchMyVans();

    expect(vans.single.contract?.token, 'ctr-active');
  });

  test('propagates contract and profile failures instead of returning partial vans', () async {
    when(() => dio.get<List<dynamic>>(_testEnv.clientDriversMeEndpoint))
        .thenAnswer(
          (_) async => _ok(_testEnv.clientDriversMeEndpoint, [
            {
              'token': 'link-1',
              'driverToken': 'drv-1',
              'driverName': 'Carlos',
              'status': 'ACTIVE',
            },
          ]),
        );

    when(() => findContractsOfLink('link-1'))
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

    when(() => findContractsOfLink('link-1'))
        .thenAnswer((_) async => const Ok(<Contract>[]));

    when(
      () => dio.get<Map<String, dynamic>>(
        _testEnv.driverProfileEndpoint('drv-1'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(
          path: _testEnv.driverProfileEndpoint('drv-1'),
        ),
      ),
    );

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
