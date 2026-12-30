import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

import '../push_notifications_fixtures.dart';

void main() {
  test('chat data becomes a chat target', () {
    expect(pushNavigationTargetFrom(chatPushData), chatPushTarget);
  });

  test('chat without a conversation token has no target', () {
    expect(pushNavigationTargetFrom(const {'type': 'chat'}), isNull);
  });

  test('chat without a counterpart name keeps an empty name', () {
    expect(
      pushNavigationTargetFrom(const {
        'type': 'chat',
        'conversationToken': 'conv-1',
      }),
      const ChatPushTarget(conversationToken: 'conv-1', counterpartName: ''),
    );
  });

  test('proposal types in English and Portuguese open proposals', () {
    for (final type in ['proposal', 'proposta', 'PROPOSTA']) {
      expect(
        pushNavigationTargetFrom({'type': type}),
        const ProposalPushTarget(),
      );
    }
  });

  test('a kept proposal push points at that proposal', () {
    expect(
      pushNavigationTargetFrom(const {
        'type': 'PROPOSAL_KEPT',
        'proposalToken': 'proposal-1',
      }),
      const ProposalPushTarget(proposalToken: 'proposal-1'),
    );
    expect(
      pushNavigationTargetFrom(const {'type': 'PROPOSAL_KEPT'}),
      const ProposalPushTarget(),
    );
  });

  test('contract types in English and Portuguese open contracts', () {
    for (final type in ['contract', 'contrato']) {
      expect(
        pushNavigationTargetFrom({'type': type}),
        const ContractPushTarget(),
      );
    }
  });

  test('API enum names map to their targets with the tokens they carry', () {
    expect(
      pushNavigationTargetFrom(const {
        'type': 'CHAT_MESSAGE',
        'conversationToken': 'conv-1',
        'counterpartName': 'Carlos',
      }),
      chatPushTarget,
    );
    for (final type in ['PROPOSAL_RECEIVED', 'PROPOSAL_DECLINED']) {
      expect(
        pushNavigationTargetFrom({'type': type, 'proposalToken': 'prop-1'}),
        const ProposalPushTarget(proposalToken: 'prop-1'),
      );
    }
    for (final type in [
      'PROPOSAL_ACCEPTED',
      'CONTRACT_DOCUMENT_READY',
      'CONTRACT_AWAITING_DRIVER_SIGNATURE',
      'CONTRACT_SIGNED',
      'CONTRACT_CANCELLED',
    ]) {
      expect(
        pushNavigationTargetFrom({'type': type, 'contractToken': 'contract-1'}),
        const ContractPushTarget(contractToken: 'contract-1'),
      );
    }
    for (final type in ['DRIVER_APPROVED', 'DRIVER_REJECTED']) {
      expect(
        pushNavigationTargetFrom({'type': type}),
        const DriverStatusPushTarget(),
      );
    }
  });

  test('unknown, missing or non-text types have no target', () {
    expect(pushNavigationTargetFrom(const {'type': 'promo'}), isNull);
    expect(pushNavigationTargetFrom(const {}), isNull);
    expect(pushNavigationTargetFrom(const {'type': 1}), isNull);
  });

  test('the contract document and signature pushes open the contract', () {
    for (final type in [
      'CONTRACT_DOCUMENT_READY',
      'CONTRACT_AWAITING_DRIVER_SIGNATURE',
      'CONTRACT_SIGNED',
      'CONTRACT_CANCELLED',
    ]) {
      expect(
        pushNavigationTargetFrom({'type': type, 'contractToken': 'c1'}),
        const ContractPushTarget(contractToken: 'c1'),
        reason: type,
      );
    }
  });
}
