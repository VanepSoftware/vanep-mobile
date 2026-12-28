import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

import '../negotiations_fixtures.dart';

const pickup = ClockTime(hour: 12, minute: 5);

const schoolExit = ClockTime(hour: 18, minute: 0);

const laterExit = ClockTime(hour: 18, minute: 15);

void main() {
  final proposal = TestProposal(
    items: [
      TestProposalItem(),
      TestProposalItem(
        dependentToken: 'dep-alice',
        dependentFirstName: 'Alice',
      ),
    ],
  );

  test('a new price compares the installments amounts', () {
    const suggestion = PriceSuggestion(installmentAmountCents: 30000);
    const change = PriceAdjustmentChange(beforeCents: 34000, afterCents: 30000);

    expect(describeAdjustmentChange(proposal, suggestion), change);
    expect(
      describeAdjustmentChangeOfSummary(TestProposalSummary(), suggestion),
      change,
    );
    expect(change.isEmpty, isFalse);
  });

  test('new installments compare the counts', () {
    const suggestion = InstallmentsSuggestion(installments: 10);
    const change = InstallmentsAdjustmentChange(before: 12, after: 10);

    expect(describeAdjustmentChange(proposal, suggestion), change);
    expect(
      describeAdjustmentChangeOfSummary(TestProposalSummary(), suggestion),
      change,
    );
  });

  test('a new period says which end moved', () {
    final change = describeAdjustmentChange(
      proposal,
      PeriodSuggestion(
        startsOn: proposal.startsOn,
        endsOn: DateTime(2027, 11, 30),
      ),
    );

    expect(
      change,
      isA<PeriodAdjustmentChange>()
          .having((change) => change.hasNewStart, 'hasNewStart', isFalse)
          .having((change) => change.hasNewEnd, 'hasNewEnd', isTrue)
          .having((change) => change.endsOnBefore, 'before', proposal.endsOn)
          .having(
            (change) => change.endsOnAfter,
            'after',
            DateTime(2027, 11, 30),
          ),
    );
  });

  test('the summary has no period nor schedule to compare', () {
    final summary = TestProposalSummary();

    expect(
      describeAdjustmentChangeOfSummary(
        summary,
        const ScheduleSuggestion(students: []),
      ),
      isNull,
    );
    expect(
      describeAdjustmentChangeOfSummary(
        summary,
        PeriodSuggestion(startsOn: proposal.startsOn, endsOn: proposal.endsOn),
      ),
      isNull,
    );
  });

  group('a new week', () {
    ScheduleAdjustmentChange changeOf(List<TestScheduleSlot> newWeek) {
      return describeScheduleChange(
        proposal,
        ScheduleSuggestion(
          students: [
            StudentWeekSuggestion(dependentToken: 'dep-alice', slots: newWeek),
          ],
        ),
      );
    }

    final currentWeek = roundTripSlotsOn(weekdaysMondayToFriday);

    test('lists only the days that differ of the student named', () {
      final change = changeOf([
        for (final slot in currentWeek)
          if (slot.leg == RouteLeg.homebound && slot.weekday == Weekday.friday)
            const TestScheduleSlot(
              weekday: Weekday.friday,
              leg: RouteLeg.homebound,
              pickupTime: laterExit,
            )
          else if (slot.leg != RouteLeg.homebound ||
              slot.weekday != Weekday.wednesday)
            slot,
      ]);
      final student = change.students.single;
      final [wednesday, friday] = student.days;

      expect(student.dependentFirstName, 'Alice');
      expect(
        wednesday,
        const WeekdayChange(
          weekday: Weekday.wednesday,
          before: {RouteLeg.outbound: pickup, RouteLeg.homebound: schoolExit},
          after: {RouteLeg.outbound: pickup},
        ),
      );
      expect(wednesday.hasNewLegs, isTrue);
      expect(friday.weekday, Weekday.friday);
      expect(friday.hasNewLegs, isFalse);
      expect(friday.changedLegs, [RouteLeg.homebound]);
      expect(friday.before[RouteLeg.homebound], schoolExit);
      expect(friday.after[RouteLeg.homebound], laterExit);
    });

    test('a day dropped or added has no legs on one side', () {
      final change = changeOf([
        ...roundTripSlotsOn([
          for (final weekday in weekdaysMondayToFriday)
            if (weekday != Weekday.monday) weekday,
        ]),
        const TestScheduleSlot(
          weekday: Weekday.saturday,
          leg: RouteLeg.outbound,
        ),
      ]);
      final [monday, saturday] = change.students.single.days;

      expect(monday.after, isEmpty);
      expect(saturday.before, isEmpty);
    });

    test('the same week is no change', () {
      expect(changeOf(currentWeek).isEmpty, isTrue);
    });
  });

  test('a suggestion equal to the proposal is empty', () {
    for (final suggestion in [
      const PriceSuggestion(installmentAmountCents: 34000),
      const InstallmentsSuggestion(installments: 12),
      PeriodSuggestion(startsOn: proposal.startsOn, endsOn: proposal.endsOn),
    ]) {
      expect(describeAdjustmentChange(proposal, suggestion).isEmpty, isTrue);
    }
  });
}
