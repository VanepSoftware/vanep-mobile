import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/auth_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/dtos/auth_session_dto.dart';

import '../auth_data_mocks.dart';

void main() {
  late MockSecureStorage storage;
  late AuthLocalDataSource local;

  setUp(() {
    storage = MockSecureStorage();
    local = AuthLocalDataSource(storage);
  });

  test('saveSession writes the session as encoded JSON', () async {
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) => Future<void>.value());
    final session = testAuthSessionDto();

    await local.saveSession(session);

    final captured =
        verify(
              () => storage.write(
                key: AuthLocalDataSource.sessionKey,
                value: captureAny(named: 'value'),
              ),
            ).captured.single
            as String;
    final decoded = jsonDecode(captured) as Map<String, dynamic>;
    expect(AuthSessionDto.fromJson(decoded), session);
  });

  test('readSession decodes the stored JSON back into a session', () async {
    final session = testAuthSessionDto();
    when(
      () => storage.read(key: AuthLocalDataSource.sessionKey),
    ).thenAnswer((_) async => jsonEncode(session.toJson()));

    expect(await local.readSession(), session);
  });

  test('readSession returns null when nothing is stored', () async {
    when(
      () => storage.read(key: AuthLocalDataSource.sessionKey),
    ).thenAnswer((_) async => null);

    expect(await local.readSession(), isNull);
  });

  test('readSession returns null on a corrupt payload', () async {
    when(
      () => storage.read(key: AuthLocalDataSource.sessionKey),
    ).thenAnswer((_) async => 'not-json');

    expect(await local.readSession(), isNull);
  });

  test('readSession returns null when the platform store fails', () async {
    when(
      () => storage.read(key: AuthLocalDataSource.sessionKey),
    ).thenThrow(PlatformException(code: 'keystore'));

    expect(await local.readSession(), isNull);
  });

  test('clearSession deletes the stored session', () async {
    when(
      () => storage.delete(key: any(named: 'key')),
    ).thenAnswer((_) => Future<void>.value());

    await local.clearSession();

    verify(() => storage.delete(key: AuthLocalDataSource.sessionKey)).called(1);
  });

  group('lastEmail', () {
    test('saveLastEmail writes the trimmed email', () async {
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) => Future<void>.value());

      await local.saveLastEmail('  ana@vanep.com.br  ');

      verify(
        () => storage.write(
          key: AuthLocalDataSource.lastEmailKey,
          value: 'ana@vanep.com.br',
        ),
      ).called(1);
    });

    test('saveLastEmail ignores blank values', () async {
      await local.saveLastEmail('   ');

      verifyNever(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      );
    });

    test('saveLastEmail ignores platform store failures', () async {
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenThrow(PlatformException(code: 'keystore'));

      await expectLater(local.saveLastEmail('ana@vanep.com.br'), completes);
    });

    test('readLastEmail returns the trimmed stored email', () async {
      when(
        () => storage.read(key: AuthLocalDataSource.lastEmailKey),
      ).thenAnswer((_) async => '  ana@vanep.com.br  ');

      expect(await local.readLastEmail(), 'ana@vanep.com.br');
    });

    test('readLastEmail returns null when missing or blank', () async {
      when(
        () => storage.read(key: AuthLocalDataSource.lastEmailKey),
      ).thenAnswer((_) async => '   ');

      expect(await local.readLastEmail(), isNull);
    });

    test('readLastEmail returns null when the platform store fails', () async {
      when(
        () => storage.read(key: AuthLocalDataSource.lastEmailKey),
      ).thenThrow(PlatformException(code: 'keystore'));

      expect(await local.readLastEmail(), isNull);
    });
  });
}
