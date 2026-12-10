import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/datasources/dependent_guardian_remote_datasource.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/repositories/dependent_guardian_repository_impl.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';

import 'dependent_guardian_fixture.dart';
import 'dependent_guardian_mocks.dart';

void main() {
  group('remote data source', () {
    late MockDio dio;
    late DependentGuardianRemoteDataSource remote;

    setUp(() {
      dio = MockDio();
      remote = DependentGuardianRemoteDataSource(
        dio: dio,
        environment: guardianEnvironment,
      );
    });

    test('reads an invited guardian with its code and permissions', () async {
      when(() => dio.get<Map<String, dynamic>>(any()))
          .thenAnswer((_) async => okResponse(guardianJson()));

      final guardian = await remote.fetchGuardian('dep-ana');

      verify(() => dio.get<Map<String, dynamic>>(guardianUrl)).called(1);
      expect(guardian.status, GuardianStatus.invited);
      expect(guardian.code, 'K7P2QX9M');
      expect(guardian.expiresAt, DateTime.utc(2026, 12, 11, 15));
      expect(
        guardian.permissions,
        const GuardianPermissions(
          canEditSchoolDays: true,
          canViewContract: true,
        ),
      );
    });

    test('maps every API status', () {
      expect(
        GuardianStatus.fromApi('AWAITING_APPROVAL'),
        GuardianStatus.awaitingApproval,
      );
      expect(GuardianStatus.fromApi('ACTIVE'), GuardianStatus.active);
      expect(GuardianStatus.fromApi('INVITED'), GuardianStatus.invited);
    });

    test('missing permission flags are read as off', () {
      expect(
        guardianPermissionsFromJson(const {}),
        const GuardianPermissions(),
      );
    });

    test('an empty body is a format error, not a blank guardian', () {
      expect(() => readDependentGuardian(null), throwsFormatException);
    });

    test('invite posts the chosen permissions', () async {
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenAnswer((_) async => okResponse(guardianJson()));

      await remote.invite(
        dependentToken: 'dep-ana',
        permissions: schoolDaysOnly,
      );

      verify(
        () => dio.post<Map<String, dynamic>>(
          'http://api.test/api/dependent/dep-ana/guardian-invite',
          data: {
            'canEditSchoolDays': true,
            'canEditDetails': false,
            'canViewContract': false,
          },
        ),
      ).called(1);
    });

    test('approve, permissions and remove hit the guardian routes', () async {
      when(() => dio.post<Map<String, dynamic>>(any()))
          .thenAnswer((_) async => okResponse(guardianJson(status: 'ACTIVE')));
      when(() => dio.put<Map<String, dynamic>>(any(), data: any(named: 'data')))
          .thenAnswer((_) async => okResponse(guardianJson(status: 'ACTIVE')));
      when(() => dio.delete<void>(any()))
          .thenAnswer((_) async => okResponse(null));

      await remote.approve('dep-ana');
      await remote.updatePermissions(
        dependentToken: 'dep-ana',
        permissions: schoolDaysOnly,
      );
      await remote.remove('dep-ana');

      verify(() => dio.post<Map<String, dynamic>>('$guardianUrl/approve'))
          .called(1);
      verify(
        () => dio.put<Map<String, dynamic>>(
          '$guardianUrl/permissions',
          data: any(named: 'data'),
        ),
      ).called(1);
      verify(() => dio.delete<void>(guardianUrl)).called(1);
    });

    test('the code is URL-encoded in preview and accept', () async {
      when(() => dio.get<Map<String, dynamic>>(any())).thenAnswer(
        (_) async => okResponse({
          'dependentName': 'Pedro Souza',
          'ownerFirstName': 'Ana',
          'expiresAt': '2026-12-11T15:00:00Z',
          'possibleDuplicate': true,
        }),
      );
      when(() => dio.post<void>(any()))
          .thenAnswer((_) async => okResponse(null));

      final preview = await remote.fetchPreview('AB/12');
      await remote.accept('AB/12');

      expect(preview.possibleDuplicate, isTrue);
      expect(preview.ownerFirstName, 'Ana');
      verify(
        () => dio.get<Map<String, dynamic>>(
          'http://api.test/api/guardian-invites/AB%2F12',
        ),
      ).called(1);
      verify(
        () => dio.post<void>(
          'http://api.test/api/guardian-invites/AB%2F12/accept',
        ),
      ).called(1);
    });
  });

  group('repository', () {
    late MockGuardianRemote remote;
    late DependentGuardianRepositoryImpl repository;

    setUp(() {
      remote = MockGuardianRemote();
      repository = DependentGuardianRepositoryImpl(remote: remote);
    });

    test('no guardian yet is an empty result, not a failure', () async {
      when(() => remote.fetchGuardian('dep-ana')).thenThrow(
        apiProblem(404, code: ApiErrorCodes.dependentGuardianNotFound),
      );

      final result = await repository.findGuardian('dep-ana');

      expect(result, isA<Ok<GuardianFailure, DependentGuardian?>>());
      expect((result as Ok).value, isNull);
    });

    test('a 404 for the dependent itself is still a failure', () async {
      when(() => remote.fetchGuardian('dep-x')).thenThrow(
        apiProblem(404, code: 'dependent.not_found', detail: 'Não encontrado.'),
      );

      final result = await repository.findGuardian('dep-x');

      expect(result.errorOrNull?.kind, GuardianFailureKind.rejected);
    });

    test('a refused code keeps the API message for the screen', () async {
      when(() => remote.accept('OLD')).thenThrow(
        apiProblem(
          422,
          code: 'guardian_invite.expired',
          detail: 'Este código expirou. Peça um novo.',
        ),
      );

      final failure = (await repository.accept('OLD')).errorOrNull;

      expect(failure?.kind, GuardianFailureKind.rejected);
      expect(failure?.detail, 'Este código expirou. Peça um novo.');
    });

    test('no connection is a network failure', () async {
      when(() => remote.fetchPreview(any())).thenThrow(networkProblem());

      final failure = (await repository.preview('ABC')).errorOrNull;

      expect(failure?.kind, GuardianFailureKind.network);
    });

    test('a server error is unexpected even with a detail', () {
      expect(
        guardianFailureFrom(apiProblem(500, detail: 'NullPointerException'))
            .kind,
        GuardianFailureKind.unexpected,
      );
    });

    test('a 4xx without a readable detail is unexpected', () {
      expect(
        guardianFailureFrom(apiProblem(409, detail: '   ')).kind,
        GuardianFailureKind.unexpected,
      );
      expect(
        guardianFailureFrom(apiProblem(400)).kind,
        GuardianFailureKind.unexpected,
      );
    });
  });
}
