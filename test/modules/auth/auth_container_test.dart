import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/auth_container.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/auth_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/auth_repository.dart';

import 'auth_mocks.dart';
import 'data/auth_data_mocks.dart';

void main() {
  late GetIt getIt;
  late MockAuthLocalDataSource local;
  late MockAuthRepository repository;

  setUp(() {
    getIt = GetIt.asNewInstance();
    local = MockAuthLocalDataSource();
    repository = MockAuthRepository();
    getIt
      ..registerSingleton<AuthLocalDataSource>(local)
      ..registerSingleton<AuthRepository>(repository);
  });

  group('buildSessionAccessTokenSource', () {
    test('readAccessToken returns stored token when unexpired', () async {
      final valid = testAuthSessionDto(
        expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      );
      when(local.readSession).thenAnswer((_) async => valid);

      final source = buildSessionAccessTokenSource(getIt);

      expect(await source.readAccessToken(), 'access-1');
      verifyNever(repository.refreshSession);
    });

    test(
      'readAccessToken proactively refreshes when stored token is expired',
      () async {
        final expired = testAuthSessionDto(
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );
        final refreshed = testAuthSessionDto(
          expiresAt: DateTime.now().add(const Duration(minutes: 15)),
        ).copyWith(accessToken: 'access-2');
        when(local.readSession).thenAnswer((_) async => expired);
        when(repository.refreshSession).thenAnswer(
          (_) async => Ok<AuthFailure, AuthSession?>(refreshed),
        );

        final source = buildSessionAccessTokenSource(getIt);

        expect(await source.readAccessToken(), 'access-2');
        verify(repository.refreshSession).called(1);
      },
    );

    test('refreshAccessToken returns the rotated token', () async {
      final previous = testAuthSessionDto(
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      final refreshed = testAuthSessionDto(
        expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      ).copyWith(accessToken: 'access-2');
      when(local.readSession).thenAnswer((_) async => previous);
      when(repository.refreshSession).thenAnswer(
        (_) async => Ok<AuthFailure, AuthSession?>(refreshed),
      );

      final source = buildSessionAccessTokenSource(getIt);

      expect(await source.refreshAccessToken(), 'access-2');
    });

    test(
      'refreshAccessToken returns null when refresh keeps the same expired token',
      () async {
        final expired = testAuthSessionDto(
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        );
        when(local.readSession).thenAnswer((_) async => expired);
        when(repository.refreshSession).thenAnswer(
          (_) async => Ok<AuthFailure, AuthSession?>(expired),
        );

        final source = buildSessionAccessTokenSource(getIt);

        expect(await source.refreshAccessToken(), isNull);
      },
    );
  });
}
