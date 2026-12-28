import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/datasources/proposal_draft_local_datasource.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/repositories/proposal_draft_repository_impl.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';

class MockSharedPreferencesAsync extends Mock
    implements SharedPreferencesAsync {}

void main() {
  late MockSharedPreferencesAsync preferences;
  late Map<String, String> stored;
  late ProposalDraftRepositoryImpl repository;
  final draftKey = ProposalDraftLocalDataSource.draftKeyOf('request-new');
  final wednesdayWithoutReturn = filledDraftOf(newRequestForSiblings)
      .withItem(
        'dep-theo',
        (item) =>
            item.withLeg(Weekday.wednesday, RouteLeg.homebound, enabled: false),
      )
      .withEnrollmentFee(34000)
      .withMessage('Tenho lugar para os dois.');

  setUp(() {
    preferences = MockSharedPreferencesAsync();
    stored = {};
    when(() => preferences.getString(any())).thenAnswer(
      (call) async => stored[call.positionalArguments.single as String],
    );
    when(() => preferences.setString(any(), any())).thenAnswer((call) async {
      final [key as String, value as String] = call.positionalArguments;
      stored[key] = value;
    });
    when(() => preferences.remove(any())).thenAnswer(
      (call) async => stored.remove(call.positionalArguments.single),
    );
    repository = ProposalDraftRepositoryImpl(
      ProposalDraftLocalDataSource(preferences),
    );
  });

  test('brings the draft back as it was, times and days included', () async {
    await repository.saveDraft(wednesdayWithoutReturn);

    expect(
      await repository.findDraft(newRequestForSiblings),
      wednesdayWithoutReturn,
    );
  });

  test('there is no draft for another request', () async {
    await repository.saveDraft(wednesdayWithoutReturn);

    expect(await repository.findDraft(adjustmentRequest), isNull);
    expect(stored, contains(draftKey));
  });

  test('drops the draft when the students changed', () async {
    await repository.saveDraft(wednesdayWithoutReturn);
    final DriverServiceRequest onlyTheo = TestDriverServiceRequest(
      token: 'request-new',
    );

    expect(await repository.findDraft(onlyTheo), isNull);
    expect(stored, isEmpty);
  });

  test('drops the draft written over another version', () async {
    await repository.saveDraft(
      wednesdayWithoutReturn,
      previousProposalToken: 'proposal-v1',
    );

    expect(
      await repository.findDraft(
        newRequestForSiblings,
        previousProposalToken: 'proposal-v2',
      ),
      isNull,
    );
    expect(stored, isEmpty);
  });

  test('drops a draft it cannot read', () async {
    for (final unreadable in ['not json', '{"items": 3}', '[]']) {
      stored[draftKey] = unreadable;

      expect(await repository.findDraft(newRequestForSiblings), isNull);
      expect(stored, isEmpty);
    }
  });

  test('keeps the conditions until they are removed', () async {
    final conditions = ProposalConditions.ofDraft(wednesdayWithoutReturn);
    expect(await repository.findDefaultConditions(), isNull);

    await repository.saveDefaultConditions(conditions);
    expect(await repository.findDefaultConditions(), conditions);

    await repository.removeDefaultConditions();
    expect(await repository.findDefaultConditions(), isNull);
  });

  test('a storage that fails never stops the driver', () async {
    when(() => preferences.getString(any())).thenThrow(Exception('disk'));
    when(() => preferences.setString(any(), any()))
        .thenThrow(Exception('disk'));
    when(() => preferences.remove(any())).thenThrow(Exception('disk'));

    await repository.saveDraft(wednesdayWithoutReturn);
    await repository.removeDefaultConditions();

    expect(await repository.findDraft(newRequestForSiblings), isNull);
    expect(await repository.findDefaultConditions(), isNull);
  });
}
