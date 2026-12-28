import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../negotiations/negotiations_fixtures.dart';

void main() {
  TestClientServiceRequest requestWith(
    ServiceRequestStatus status, {
    ServiceRequestWithdrawalReason? withdrawalReason,
  }) => TestClientServiceRequest(
    status: status,
    withdrawalReason: withdrawalReason,
  );

  final contractedElsewhere = requestWith(
    ServiceRequestStatus.withdrawn,
    withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
  );

  test('a request without a proposal follows its own status', () {
    final stages = {
      for (final status in ServiceRequestStatus.values)
        status: negotiationStageOf(requestWith(status), null),
    };

    expect(stages, {
      ServiceRequestStatus.open: NegotiationStage.waitingForDriver,
      ServiceRequestStatus.answered: NegotiationStage.answered,
      ServiceRequestStatus.converted: NegotiationStage.answered,
      ServiceRequestStatus.declined: NegotiationStage.endedByDriver,
      ServiceRequestStatus.expired: NegotiationStage.requestExpired,
      ServiceRequestStatus.withdrawn: NegotiationStage.cancelledByFamily,
    });
    expect(
      negotiationStageOf(contractedElsewhere, null),
      NegotiationStage.contractedElsewhere,
    );
  });

  test('a proposal of an answered request follows the proposal', () {
    final request = requestWith(ServiceRequestStatus.answered);
    final stages = {
      for (final status in ProposalStatus.values)
        status: negotiationStageOf(request, TestProposal(status: status)),
    };

    expect(stages, {
      ProposalStatus.sent: NegotiationStage.proposalOpen,
      ProposalStatus.superseded: NegotiationStage.oldVersion,
      ProposalStatus.accepted: NegotiationStage.accepted,
      ProposalStatus.declined: NegotiationStage.declinedByFamily,
      ProposalStatus.expired: NegotiationStage.proposalExpired,
      ProposalStatus.withdrawn: NegotiationStage.endedByDriver,
    });
  });

  test('a withdrawn proposal says who closed the request', () {
    final withdrawn = TestProposal(status: ProposalStatus.withdrawn);

    expect(
      negotiationStageOf(contractedElsewhere, withdrawn),
      NegotiationStage.contractedElsewhere,
    );
    expect(
      negotiationStageOf(
        requestWith(ServiceRequestStatus.withdrawn),
        withdrawn,
      ),
      NegotiationStage.cancelledByFamily,
    );
  });

  // Declining a proposal withdraws the request too.
  test('a proposal the family declined is not a cancelled request', () {
    expect(
      negotiationStageOf(
        requestWith(ServiceRequestStatus.withdrawn),
        TestProposal(status: ProposalStatus.declined),
      ),
      NegotiationStage.declinedByFamily,
    );
  });

  test('only a driver who left or did not answer brings other proposals', () {
    expect(
      NegotiationStage.values.where((stage) => stage.offersOtherProposals),
      [NegotiationStage.requestExpired, NegotiationStage.endedByDriver],
    );
  });
}
