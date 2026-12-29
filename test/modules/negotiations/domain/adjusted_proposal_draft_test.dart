import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/installment_preview.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

import '../negotiations_fixtures.dart';

void main() {
  const price300 = PriceSuggestion(installmentAmountCents: 30000);
  const tenInstallments = InstallmentsSuggestion(installments: 10);

  final request = TestDriverServiceRequest(
    items: [
      TestDriverRequestItem(),
      TestDriverRequestItem(
        dependentToken: 'dep-alice',
        dependentFirstName: 'Alice',
      ),
    ],
  );

  TestProposal proposalAsking(
    List<ProposalAdjustmentSuggestion?> suggestions, {
    DateTime? answeredAt,
  }) {
    return TestProposal(
      enrollmentFeeCents: 20000,
      items: [
        TestProposalItem(),
        TestProposalItem(
          dependentToken: 'dep-alice',
          dependentFirstName: 'Alice',
        ),
      ],
      adjustments: [
        for (final (index, suggestion) in suggestions.indexed)
          TestProposalAdjustment(
            createdAt: DateTime.utc(2026, 10, 2, 10 + index),
            suggestion: suggestion,
            answeredAt: answeredAt,
          ),
      ],
    );
  }

  ProposalDraft draftOf(TestProposal proposal) {
    return applyPendingAdjustments(proposal, request);
  }

  final unchanged = ProposalDraft.fromProposal(proposalAsking([]), request);

  test('a new price sets the total by the installments', () {
    expect(
      draftOf(proposalAsking([price300])),
      unchanged.withTotalAmount(360000),
    );
  });

  test('new installments keep the total and change the installment', () {
    final draft = draftOf(proposalAsking([tenInstallments]));

    expect(draft, unchanged.withInstallments(10));
    expect(draft.totalAmountCents, 408000);
    expect(previewInstallmentAmount(408000, 10), 40800);
  });

  test('a new price with new installments multiplies both', () {
    for (final suggestions in [
      [price300, tenInstallments],
      [tenInstallments, price300],
    ]) {
      expect(
        draftOf(proposalAsking(suggestions)),
        unchanged.withInstallments(10).withTotalAmount(300000),
      );
    }
  });

  test('the latest price wins', () {
    final draft = draftOf(
      proposalAsking([
        const PriceSuggestion(installmentAmountCents: 25000),
        price300,
      ]),
    );

    expect(draft.totalAmountCents, 360000);
  });

  test('a new period changes only the dates', () {
    final draft = draftOf(
      proposalAsking([
        PeriodSuggestion(
          startsOn: DateTime(2027, 2, 15),
          endsOn: DateTime(2027, 11, 30),
        ),
      ]),
    );

    expect(
      draft,
      unchanged
          .withStartsOn(DateTime(2027, 2, 15))
          .withEndsOn(DateTime(2027, 11, 30)),
    );
  });

  test('a new week replaces the week of the student named only', () {
    const newPickup = ClockTime(hour: 11, minute: 50);
    final draft = draftOf(
      proposalAsking([
        const ScheduleSuggestion(
          students: [
            StudentWeekSuggestion(
              dependentToken: 'dep-alice',
              slots: [
                TestScheduleSlot(
                  weekday: Weekday.monday,
                  leg: RouteLeg.outbound,
                  pickupTime: newPickup,
                ),
              ],
            ),
          ],
        ),
      ]),
    );
    final [theo, alice] = draft.items;

    expect(theo, unchanged.items.first);
    expect(alice.timesBySlot, {(Weekday.monday, RouteLeg.outbound): newPickup});
  });

  test('pending adjustments of different types are applied together', () {
    final draft = draftOf(
      proposalAsking([
        price300,
        PeriodSuggestion(
          startsOn: DateTime(2027, 2, 1),
          endsOn: DateTime(2027, 11, 30),
        ),
      ]),
    );

    expect(
      draft,
      unchanged.withTotalAmount(360000).withEndsOn(DateTime(2027, 11, 30)),
    );
  });

  test('an answered adjustment and "other" change nothing', () {
    expect(
      draftOf(
        proposalAsking([price300], answeredAt: DateTime.utc(2026, 10, 3)),
      ),
      unchanged,
    );
    expect(draftOf(proposalAsking([null])), unchanged);
  });
}
