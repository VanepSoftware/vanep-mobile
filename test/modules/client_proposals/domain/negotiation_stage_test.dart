import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../negotiations/negotiations_fixtures.dart';

void main() {
  final now = DateTime.utc(2026, 10, 8);

  NegotiationStage stageOf(ServiceRequest request, Proposal? proposal) =>
      negotiationStageOf(request, proposal, now: now);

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
        status: stageOf(requestWith(status), null),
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
      stageOf(contractedElsewhere, null),
      NegotiationStage.contractedElsewhere,
    );
  });

  test('a proposal of an answered request follows the proposal', () {
    final request = requestWith(ServiceRequestStatus.answered);
    final stages = {
      for (final status in ProposalStatus.values)
        status: stageOf(
          request,
          TestProposal(
            status: status,
            declineReason: status == ProposalStatus.declined
                ? ProposalDeclineReason.priceTooHigh
                : null,
          ),
        ),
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
      stageOf(contractedElsewhere, withdrawn),
      NegotiationStage.contractedElsewhere,
    );
    expect(
      stageOf(requestWith(ServiceRequestStatus.withdrawn), withdrawn),
      NegotiationStage.cancelledByFamily,
    );
  });

  // Declining a proposal withdraws the request too, and only then the proposal
  // has a reason.
  test('only a decline with a reason is not a cancelled request', () {
    final cancelled = requestWith(ServiceRequestStatus.withdrawn);

    expect(
      stageOf(
        cancelled,
        TestProposal(
          status: ProposalStatus.declined,
          declineReason: ProposalDeclineReason.other,
        ),
      ),
      NegotiationStage.declinedByFamily,
    );
    final closedWithTheRequest = TestProposal(status: ProposalStatus.declined);
    expect(
      stageOf(cancelled, closedWithTheRequest),
      NegotiationStage.cancelledByFamily,
    );
    expect(
      stageOf(contractedElsewhere, closedWithTheRequest),
      NegotiationStage.contractedElsewhere,
    );
  });

  test('a proposal past its validity expired before the API says so', () {
    final sent = TestProposal(validUntil: now);
    final answered = requestWith(ServiceRequestStatus.answered);

    expect(stageOf(answered, sent), NegotiationStage.proposalExpired);
    expect(
      stageOf(
        answered,
        TestProposal(validUntil: now.add(const Duration(minutes: 1))),
      ),
      NegotiationStage.proposalOpen,
    );
  });

  test('after a proposal expired, the request says how it ended', () {
    final expired = TestProposal(status: ProposalStatus.expired);
    final stages = {
      for (final status in [
        ServiceRequestStatus.open,
        ServiceRequestStatus.expired,
        ServiceRequestStatus.declined,
        ServiceRequestStatus.withdrawn,
      ])
        status: stageOf(requestWith(status), expired),
    };

    expect(stages, {
      ServiceRequestStatus.open: NegotiationStage.proposalExpired,
      ServiceRequestStatus.expired: NegotiationStage.proposalExpired,
      ServiceRequestStatus.declined: NegotiationStage.endedByDriver,
      ServiceRequestStatus.withdrawn: NegotiationStage.cancelledByFamily,
    });
  });

  test('an expired proposal with a newer one is an old version', () {
    final request = TestClientServiceRequest(
      status: ServiceRequestStatus.answered,
      currentProposal: TestProposalSummary(version: 2),
    );

    expect(
      stageOf(request, TestProposal(status: ProposalStatus.expired)),
      NegotiationStage.oldVersion,
    );
  });

  test('a request nobody answered after the driver took it back expired', () {
    expect(
      stageOf(
        requestWith(ServiceRequestStatus.expired),
        TestProposal(status: ProposalStatus.withdrawn),
      ),
      NegotiationStage.requestExpired,
    );
  });

  test('only a driver who left or did not answer brings other proposals', () {
    expect(
      NegotiationStage.values.where((stage) => stage.offersOtherProposals),
      [NegotiationStage.requestExpired, NegotiationStage.endedByDriver],
    );
  });
}
