import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/assistant/data/datasources/assistant_remote_datasource.dart';
import 'package:vanep_mobile/modules/assistant/data/dtos/assistant_van_dto.dart';
import 'package:vanep_mobile/modules/assistant/data/repositories/assistant_repository_impl.dart';
import 'package:vanep_mobile/modules/assistant/domain/failures/assistant_failure.dart';

class MockAssistantRemoteDataSource extends Mock
    implements AssistantRemoteDataSource {}

DioException _dioException(int? statusCode, {Object? data}) {
  final requestOptions = RequestOptions(path: '');
  return DioException(
    requestOptions: requestOptions,
    response: statusCode != null
        ? Response<Object?>(
            requestOptions: requestOptions,
            statusCode: statusCode,
            data: data,
          )
        : null,
  );
}

void main() {
  late MockAssistantRemoteDataSource remote;
  late AssistantRepositoryImpl repository;

  setUp(() {
    remote = MockAssistantRemoteDataSource();
    repository = AssistantRepositoryImpl(remote: remote);
  });

  group('getLinkedVans', () {
    test('returns Ok with list of vans when call succeeds', () async {
      const van = AssistantVanDto(
        token: 'v-1',
        driverToken: 'd-1',
        driverName: 'Marcos',
        plate: 'ABC-1234',
        model: 'Van',
      );

      when(() => remote.fetchLinkedVans()).thenAnswer((_) async => [van]);

      final result = await repository.getLinkedVans();

      expect(result.isOk, isTrue);
      expect(result.valueOrNull, hasLength(1));
    });

    test('returns Err(unauthorized) for auth.unauthenticated', () async {
      when(
        () => remote.fetchLinkedVans(),
      ).thenThrow(_dioException(401, data: {'code': 'auth.unauthenticated'}));

      final result = await repository.getLinkedVans();

      expect(result.errorOrNull, AssistantFailure.unauthorized);
    });

    test('a 404 is unexpected', () async {
      when(remote.fetchLinkedVans).thenThrow(
        _dioException(404, data: {'code': 'assistant.profile.not_found'}),
      );

      final result = await repository.getLinkedVans();

      expect(result.errorOrNull, AssistantFailure.unexpected);
    });
  });

  group('invite response', () {
    test('accept posts to the API and returns Ok', () async {
      when(() => remote.acceptInvite('invite')).thenAnswer((_) async {});

      final result = await repository.acceptInvite('invite');

      expect(result.isOk, isTrue);
      verify(() => remote.acceptInvite('invite')).called(1);
    });

    test('accept returns Err(network) when the network fails', () async {
      when(() => remote.acceptInvite(any())).thenThrow(_dioException(null));

      final result = await repository.acceptInvite('invite');

      expect(result.errorOrNull, AssistantFailure.network);
    });

    test('accept maps an invite that is gone', () async {
      when(() => remote.acceptInvite(any())).thenThrow(
        _dioException(404, data: {'code': 'assistant.invite.not_found'}),
      );

      final result = await repository.acceptInvite('invite');

      expect(result.errorOrNull, AssistantFailure.inviteNotFound);
    });

    test('accept maps an expired invite', () async {
      when(() => remote.acceptInvite(any())).thenThrow(
        _dioException(410, data: {'code': 'assistant.invite.expired'}),
      );

      final result = await repository.acceptInvite('invite');

      expect(result.errorOrNull, AssistantFailure.expiredInvite);
    });

    test('reject maps an HTTP failure', () async {
      when(
        () => remote.rejectInvite('invite'),
      ).thenThrow(_dioException(401, data: {'code': 'auth.unauthenticated'}));

      final result = await repository.rejectInvite('invite');

      expect(result.errorOrNull, AssistantFailure.unauthorized);
    });
  });
}
