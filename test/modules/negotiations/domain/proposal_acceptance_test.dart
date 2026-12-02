import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_acceptance.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

import '../negotiations_fixtures.dart';

void main() {
  test('the open version can be accepted', () {
    expect(TestProposal().canBeAccepted, isTrue);
  });

  test('a version held by the driver documents cannot be accepted', () {
    expect(TestProposal(awaitingCredentials: true).canBeAccepted, isFalse);
  });

  test('a version that is not open cannot be accepted', () {
    for (final status in ProposalStatus.values) {
      if (status == ProposalStatus.sent) continue;
      expect(TestProposal(status: status).canBeAccepted, isFalse);
    }
  });
}
