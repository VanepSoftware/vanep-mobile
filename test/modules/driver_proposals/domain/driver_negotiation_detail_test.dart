import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';

DriverNegotiationDetail detailOf(
  ServiceRequestStatus status, {
  List<Proposal> versions = const [],
  ServiceRequestWithdrawalReason? withdrawalReason,
}) {
  return DriverNegotiationDetail(
    request: TestDriverServiceRequest(
      status: status,
      withdrawalReason: withdrawalReason,
    ),
    versions: versions,
  );
}

void main() {
  Proposal versionWith(ProposalStatus status) => TestProposal(status: status);

  final stages = <String, (DriverNegotiationDetail, DriverNegotiationStage)>{
    'a request without a proposal is open': (
      detailOf(ServiceRequestStatus.open),
      DriverNegotiationStage.open,
    ),
    'a request the driver did not answer expired': (
      detailOf(ServiceRequestStatus.expired),
      DriverNegotiationStage.requestExpired,
    ),
    'an expired proposal opens the request again': (
      detailOf(
        ServiceRequestStatus.open,
        versions: [versionWith(ProposalStatus.expired)],
      ),
      DriverNegotiationStage.proposalExpired,
    ),
    'an expired proposal is still that after the request expires': (
      detailOf(
        ServiceRequestStatus.expired,
        versions: [versionWith(ProposalStatus.expired)],
      ),
      DriverNegotiationStage.proposalExpired,
    ),
    'a sent proposal waits for the family': (
      detailOf(ServiceRequestStatus.answered, versions: [keptVersion]),
      DriverNegotiationStage.waitingForFamily,
    ),
    'an adjustment without an answer waits for the driver': (
      detailOf(
        ServiceRequestStatus.answered,
        versions: [versionWithAdjustment],
      ),
      DriverNegotiationStage.adjustmentRequested,
    ),
    'a converted request was accepted': (
      detailOf(
        ServiceRequestStatus.converted,
        versions: [versionWith(ProposalStatus.accepted)],
      ),
      DriverNegotiationStage.accepted,
    ),
    'a declined request was ended by the driver': (
      detailOf(ServiceRequestStatus.declined),
      DriverNegotiationStage.declinedByDriver,
    ),
    'a proposal the family declined': (
      detailOf(
        ServiceRequestStatus.withdrawn,
        versions: [
          TestProposal(
            status: ProposalStatus.declined,
            declineReason: ProposalDeclineReason.priceTooHigh,
          ),
        ],
      ),
      DriverNegotiationStage.proposalDeclined,
    ),
    'a family that cancelled with a live proposal': (
      detailOf(
        ServiceRequestStatus.withdrawn,
        versions: [versionWith(ProposalStatus.declined)],
      ),
      DriverNegotiationStage.cancelledByFamily,
    ),
    'a family that closed with another driver over a live proposal': (
      detailOf(
        ServiceRequestStatus.withdrawn,
        versions: [versionWith(ProposalStatus.declined)],
        withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
      ),
      DriverNegotiationStage.contractedElsewhere,
    ),
    'a family that closed with another driver': (
      detailOf(
        ServiceRequestStatus.withdrawn,
        withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
      ),
      DriverNegotiationStage.contractedElsewhere,
    ),
    'a family that gave up': (
      detailOf(ServiceRequestStatus.withdrawn),
      DriverNegotiationStage.cancelledByFamily,
    ),
  };

  for (final MapEntry(key: name, value: (detail, stage)) in stages.entries) {
    test(name, () => expect(detail.stage, stage));
  }

  test('only what cannot go on is closed', () {
    expect(DriverNegotiationStage.values.where((stage) => stage.isClosed), [
      DriverNegotiationStage.proposalDeclined,
      DriverNegotiationStage.declinedByDriver,
      DriverNegotiationStage.requestExpired,
      DriverNegotiationStage.contractedElsewhere,
      DriverNegotiationStage.cancelledByFamily,
    ]);
  });

  test('the latest version leads, whatever the order', () {
    final second = TestProposal(token: 'proposal-v2', version: 2);
    final detail = detailOf(
      ServiceRequestStatus.answered,
      versions: [second, versionWith(ProposalStatus.superseded)],
    );

    expect(detail.latestProposal, second);
    expect(detail.pendingAdjustments, isEmpty);
  });

  test('a kept version takes the place of the one it answers', () {
    final detail = detailOf(
      ServiceRequestStatus.answered,
      versions: [versionWithAdjustment],
    ).replacingVersion(keptVersion);

    expect(detail.versions, [keptVersion]);
    expect(detail.stage, DriverNegotiationStage.waitingForFamily);
  });
}
