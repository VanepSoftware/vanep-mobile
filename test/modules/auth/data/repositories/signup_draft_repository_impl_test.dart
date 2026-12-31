import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/signup_draft_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/repositories/signup_draft_repository_impl.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

import '../../account_fixtures.dart';
import '../auth_data_mocks.dart';

void main() {
  const key = SignupDraftLocalDataSource.draftKey;
  late MockSecureStorage storage;
  late SignupDraftRepositoryImpl repository;
  late Map<String, String> stored;
  late DateTime now;

  setUp(() {
    storage = MockSecureStorage();
    stored = {};
    now = signupNow;
    repository = SignupDraftRepositoryImpl(
      SignupDraftLocalDataSource(storage),
      clock: () => now,
    );
    when(() => storage.read(key: key)).thenAnswer((_) async => stored[key]);
    when(() => storage.delete(key: key)).thenAnswer((_) async {
      stored.remove(key);
    });
    when(
      () => storage.write(
        key: key,
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      stored[key] = call.namedArguments[#value] as String;
    });
  });

  final driverDraft = SignupDraft(
    form: validDriverSignupForm,
    code: SignupCode(
      email: 'ana@vanep.com.br',
      expiresAt: signupNow.add(const Duration(minutes: 30)),
      resendAt: signupNow.add(const Duration(hours: 5)),
      isLimited: true,
    ),
  );

  test('brings back everything but the password', () async {
    await repository.saveDraft(driverDraft);

    final found = await repository.findDraft(UserType.driver);

    expect(found, driverDraft);
    expect(found?.form.password, isEmpty);
    expect(found?.form.gender, Gender.female);
    expect(found?.form.birthDate, DateTime(1990, 5, 15));
  });

  test('never writes the password', () async {
    await repository.saveDraft(signupDraft);

    expect(stored[key], isNot(contains('Secret@1')));
    expect(
      (jsonDecode(stored[key]!) as Map).keys.where(
        (field) => '$field'.toLowerCase().contains('password'),
      ),
      isEmpty,
    );
  });

  test('a draft of another account type stays where it is', () async {
    await repository.saveDraft(driverDraft);

    expect(await repository.findDraft(UserType.client), isNull);
    expect(await repository.findDraft(UserType.driver), driverDraft);
  });

  test('a draft of 30 minutes is removed', () async {
    await repository.saveDraft(driverDraft);
    now = signupNow.add(const Duration(minutes: 30));

    expect(await repository.findDraft(UserType.driver), isNull);
    expect(stored, isEmpty);
  });

  test('a draft from a clock that went back is removed', () async {
    await repository.saveDraft(driverDraft);
    now = signupNow.subtract(const Duration(hours: 1));

    expect(await repository.findDraft(UserType.driver), isNull);
    expect(stored, isEmpty);
  });

  test('opening the app removes only what expired', () async {
    await repository.saveDraft(driverDraft);

    await repository.removeExpiredDraft();
    expect(stored, isNotEmpty);

    now = signupNow.add(const Duration(minutes: 31));
    await repository.removeExpiredDraft();
    expect(stored, isEmpty);
  });

  test('a draft that cannot be read is no draft', () async {
    stored[key] = '{"type":"driver"}';

    expect(await repository.findDraft(UserType.driver), isNull);
    expect(stored, isEmpty);
  });

  test('a storage failure never reaches the sign-up', () async {
    final failure = PlatformException(code: 'locked');
    when(() => storage.read(key: key)).thenThrow(failure);
    when(() => storage.delete(key: key)).thenThrow(failure);
    when(
      () => storage.write(
        key: key,
        value: any(named: 'value'),
      ),
    ).thenThrow(failure);

    await repository.saveDraft(driverDraft);
    await repository.removeDraft();

    expect(await repository.findDraft(UserType.driver), isNull);
  });
}
