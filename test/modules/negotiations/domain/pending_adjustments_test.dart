import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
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
}
