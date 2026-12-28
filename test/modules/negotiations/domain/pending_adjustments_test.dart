import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

import '../negotiations_fixtures.dart';

void main() {
  final answered = TestProposalAdjustment(
    createdAt: DateTime.utc(2026, 10, 2, 10),
    answeredAt: DateTime.utc(2026, 10, 2, 12),
  );

  test('an open version waits for the adjustments not answered yet', () {
    final proposal = TestProposal(
      adjustments: [answered, pendingPriceAdjustment],
    );

    expect(pendingAdjustmentsOf(proposal), [pendingPriceAdjustment]);
  });

  test('a replaced version waits for nothing', () {
    final proposal = TestProposal(
      status: ProposalStatus.superseded,
      adjustments: [pendingPriceAdjustment],
    );

    expect(pendingAdjustmentsOf(proposal), isEmpty);
  });

  group('the latest suggestions', () {
    final first = DateTime.utc(2026, 10, 2, 15);
    final later = DateTime.utc(2026, 10, 3, 9);

    test('the latest of each type wins, whatever the order', () {
      final suggestions = latestSuggestionsOf([
        TestProposalAdjustment(
          createdAt: later,
          suggestion: const PriceSuggestion(installmentAmountCents: 30000),
        ),
        TestProposalAdjustment(createdAt: first),
        TestProposalAdjustment(
          createdAt: first,
          suggestion: const InstallmentsSuggestion(installments: 10),
        ),
      ]);

      expect(suggestions, const [
        PriceSuggestion(installmentAmountCents: 30000),
        InstallmentsSuggestion(installments: 10),
      ]);
    });

    test('the latest week of each student wins', () {
      StudentWeekSuggestion weekOf(String student, TestScheduleSlot slot) {
        return StudentWeekSuggestion(dependentToken: student, slots: [slot]);
      }

      const monday = TestScheduleSlot(
        weekday: Weekday.monday,
        leg: RouteLeg.outbound,
      );
      const friday = TestScheduleSlot(
        weekday: Weekday.friday,
        leg: RouteLeg.outbound,
      );

      final suggestions = latestSuggestionsOf([
        TestProposalAdjustment(
          createdAt: first,
          suggestion: ScheduleSuggestion(
            students: [weekOf('dep-theo', monday), weekOf('dep-alice', monday)],
          ),
        ),
        TestProposalAdjustment(
          createdAt: later,
          suggestion: ScheduleSuggestion(
            students: [weekOf('dep-alice', friday)],
          ),
        ),
      ]);

      expect(suggestions, [
        ScheduleSuggestion(
          students: [weekOf('dep-theo', monday), weekOf('dep-alice', friday)],
        ),
      ]);
    });

    test('"other" has nothing to apply', () {
      expect(
        latestSuggestionsOf([
          TestProposalAdjustment(createdAt: first, suggestion: null),
        ]),
        isEmpty,
      );
    });
  });
}
