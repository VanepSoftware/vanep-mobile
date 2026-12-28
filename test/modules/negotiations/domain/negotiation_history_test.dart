import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../negotiations_fixtures.dart';

final versionOneSentAt = DateTime.utc(2026, 10, 2, 9);
final adjustmentAt = DateTime.utc(2026, 10, 2, 15);
final versionTwoSentAt = DateTime.utc(2026, 10, 3, 10);

TestProposal versionOne({ProposalStatus status = ProposalStatus.superseded}) {
  return TestProposal(
    status: status,
    createdAt: versionOneSentAt,
    adjustments: [TestProposalAdjustment(createdAt: adjustmentAt)],
  );
}

TestProposal versionTwo({
  ProposalStatus status = ProposalStatus.sent,
  DateTime? acceptedAt,
  DateTime? updatedAt,
}) {
  return TestProposal(
    token: 'proposal-v2',
    version: 2,
    status: status,
    installmentAmountCents: 30000,
    createdAt: versionTwoSentAt,
    acceptedAt: acceptedAt,
    updatedAt: updatedAt,
  );
}

void main() {
  test('a request without proposals has only the request', () {
    final history = buildNegotiationHistory(TestDriverServiceRequest(), []);

    expect(history, [RequestSentEvent(at: requestCreatedAt)]);
  });

  test('lists the request, versions and adjustments by date', () {
    final history = buildNegotiationHistory(
      TestDriverServiceRequest(status: ServiceRequestStatus.answered),
      [versionTwo(), versionOne()],
    );

    expect(history, [
      RequestSentEvent(at: requestCreatedAt),
      ProposalSentEvent(
        at: versionOneSentAt,
        proposalToken: 'proposal-v1',
        version: 1,
        installmentAmountCents: 34000,
        isOpen: false,
      ),
      AdjustmentRequestedEvent(
        at: adjustmentAt,
        suggestion: const PriceSuggestion(installmentAmountCents: 29000),
        isAnswered: true,
      ),
      ProposalSentEvent(
        at: versionTwoSentAt,
        proposalToken: 'proposal-v2',
        version: 2,
        installmentAmountCents: 30000,
        isOpen: true,
      ),
    ]);
  });

  test('a kept version shows once after the adjustments it answered', () {
    final keptAt = DateTime.utc(2026, 10, 2, 18);
    final history = buildNegotiationHistory(TestDriverServiceRequest(), [
      TestProposal(
        createdAt: versionOneSentAt,
        adjustments: [
          TestProposalAdjustment(createdAt: adjustmentAt, answeredAt: keptAt),
          TestProposalAdjustment(
            createdAt: adjustmentAt.add(const Duration(hours: 1)),
            answeredAt: keptAt,
          ),
        ],
      ),
    ]);

    expect(history.whereType<ProposalKeptEvent>(), [
      ProposalKeptEvent(at: keptAt, proposalToken: 'proposal-v1', version: 1),
    ]);
    expect(
      history.last,
      ProposalKeptEvent(at: keptAt, proposalToken: 'proposal-v1', version: 1),
    );
  });

  test('an adjustment without a suggestion keeps its message', () {
    final history = buildNegotiationHistory(TestDriverServiceRequest(), [
      TestProposal(
        createdAt: versionOneSentAt,
        adjustments: [
          TestProposalAdjustment(
            createdAt: adjustmentAt,
            suggestion: null,
            note: 'Pode buscar 10 min antes?',
          ),
        ],
      ),
    ]);

    expect(
      history.last,
      AdjustmentRequestedEvent(
        at: adjustmentAt,
        note: 'Pode buscar 10 min antes?',
      ),
    );
  });

  test('ends with the acceptance', () {
    final acceptedAt = DateTime.utc(2026, 10, 4, 8);

    final history = buildNegotiationHistory(
      TestDriverServiceRequest(status: ServiceRequestStatus.converted),
      [
        versionOne(),
        versionTwo(status: ProposalStatus.accepted, acceptedAt: acceptedAt),
      ],
    );

    expect(history.last, ProposalAcceptedEvent(at: acceptedAt, version: 2));
  });

  test('ends with the family declining the proposal', () {
    final declinedAt = DateTime.utc(2026, 10, 4, 8);

    final history = buildNegotiationHistory(
      TestDriverServiceRequest(status: ServiceRequestStatus.withdrawn),
      [
        TestProposal(
          version: 2,
          status: ProposalStatus.declined,
          declineReason: ProposalDeclineReason.priceTooHigh,
          updatedAt: declinedAt,
        ),
      ],
    );

    expect(history.last, ProposalDeclinedEvent(at: declinedAt, version: 2));
  });

  // The API closes the open proposal as declined, without a reason.
  test('ends with the family cancelling while it had a proposal', () {
    final closedAt = DateTime.utc(2026, 10, 4, 8);

    final history = buildNegotiationHistory(
      TestDriverServiceRequest(
        status: ServiceRequestStatus.withdrawn,
        updatedAt: closedAt,
      ),
      [versionTwo(status: ProposalStatus.declined, updatedAt: closedAt)],
    );

    expect(history.whereType<ProposalDeclinedEvent>(), isEmpty);
    expect(
      history.last,
      NegotiationClosedEvent(
        at: closedAt,
        closure: RequestClosure.cancelledByFamily,
        hadProposal: true,
      ),
    );
  });

  test('ends with the driver declining the request', () {
    final declinedAt = DateTime.utc(2026, 10, 2, 8);

    final history = buildNegotiationHistory(
      TestDriverServiceRequest(
        status: ServiceRequestStatus.declined,
        updatedAt: declinedAt,
      ),
      [],
    );

    expect(history.last, RequestDeclinedEvent(at: declinedAt));
  });

  test('ends with the family cancelling or signing with another driver', () {
    final closedAt = DateTime.utc(2026, 10, 4, 8);

    expect(
      buildNegotiationHistory(
        TestDriverServiceRequest(
          status: ServiceRequestStatus.withdrawn,
          updatedAt: closedAt,
        ),
        [],
      ).last,
      NegotiationClosedEvent(
        at: closedAt,
        closure: RequestClosure.cancelledByFamily,
        hadProposal: false,
      ),
    );
    expect(
      buildNegotiationHistory(
        TestDriverServiceRequest(
          status: ServiceRequestStatus.withdrawn,
          withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
          updatedAt: closedAt,
        ),
        [versionTwo(status: ProposalStatus.withdrawn)],
      ).last,
      NegotiationClosedEvent(
        at: closedAt,
        closure: RequestClosure.contractedElsewhere,
        hadProposal: true,
      ),
    );
  });

  test('events at the same moment keep the negotiation order', () {
    final history = buildNegotiationHistory(
      TestDriverServiceRequest(createdAt: versionOneSentAt),
      [TestProposal(createdAt: versionOneSentAt)],
    );

    expect(history.first, isA<RequestSentEvent>());
    expect(history.last, isA<ProposalSentEvent>());
  });
}
