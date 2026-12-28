import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/proposal_adjustment_dto.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

import '../negotiation_json_fixtures.dart';

void main() {
  ProposalAdjustment read(Object? field, Object? suggestion) {
    return ProposalAdjustmentDto.fromJson(
      adjustmentJson(field: field, suggestion: suggestion, note: 'Pode ser?'),
    );
  }

  test('reads the price in cents', () {
    expect(
      read('PRICE', {'installmentAmount': 299.9}).suggestion,
      const PriceSuggestion(installmentAmountCents: 29990),
    );
  });

  test('reads the installments', () {
    expect(
      read('INSTALLMENTS', {'installments': 10}).suggestion,
      const InstallmentsSuggestion(installments: 10),
    );
  });

  test('reads the period', () {
    expect(
      read('PERIOD', {
        'startsOn': '2027-02-01',
        'endsOn': '2027-11-30',
      }).suggestion,
      PeriodSuggestion(
        startsOn: DateTime(2027, 2, 1),
        endsOn: DateTime(2027, 11, 30),
      ),
    );
  });

  test('reads the new week of each student that changes', () {
    final adjustment = read('SCHEDULE', newWeekOfTheoJson);
    final student =
        (adjustment.suggestion! as ScheduleSuggestion).students.single;
    final slot = student.slots.single;

    expect(adjustment.field, ProposalAdjustmentField.schedule);
    expect(student.dependentToken, 'dep-theo');
    expect(slot.weekday, Weekday.monday);
    expect(slot.leg, RouteLeg.outbound);
    expect(slot.pickupTime, const ClockTime(hour: 12, minute: 5));
  });

  test('"other" has only the message', () {
    final adjustment = read('OTHER', null);

    expect(adjustment.suggestion, isNull);
    expect(adjustment.field, ProposalAdjustmentField.other);
    expect(adjustment.note, 'Pode ser?');
  });

  for (final (reason, field, suggestion) in <(String, Object?, Object?)>[
    ('an unknown field', 'FUTURE_FIELD', {'value': 1}),
    ('a missing field', null, null),
    ('a missing suggestion', 'PRICE', null),
    ('the shape of another field', 'PRICE', {'installments': 10}),
    ('an unreadable date', 'PERIOD', {'startsOn': 'x', 'endsOn': 'y'}),
    (
      'an unreadable slot',
      'SCHEDULE',
      {
        'students': [
          {
            'dependentToken': 'dep-theo',
            'slots': [
              {'weekday': 'SOMEDAY'},
            ],
          },
        ],
      },
    ),
    ('students that are not a list', 'SCHEDULE', {'students': 'x'}),
  ]) {
    test('$reason reads as "other" and keeps the message', () {
      final adjustment = read(field, suggestion);

      expect(adjustment.field, ProposalAdjustmentField.other);
      expect(adjustment.note, 'Pode ser?');
    });
  }
}
