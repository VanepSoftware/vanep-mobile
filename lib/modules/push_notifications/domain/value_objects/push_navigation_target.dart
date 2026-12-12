import 'package:equatable/equatable.dart';

sealed class PushNavigationTarget extends Equatable {
  const PushNavigationTarget();

  @override
  List<Object?> get props => [];
}

final class ChatPushTarget extends PushNavigationTarget {
  const ChatPushTarget({
    required this.conversationToken,
    required this.counterpartName,
  });

  final String conversationToken;

  final String counterpartName;

  @override
  List<Object?> get props => [conversationToken, counterpartName];
}

final class ProposalPushTarget extends PushNavigationTarget {
  const ProposalPushTarget({this.proposalToken});

  final String? proposalToken;

  @override
  List<Object?> get props => [proposalToken];
}

final class ContractPushTarget extends PushNavigationTarget {
  const ContractPushTarget({this.contractToken});

  final String? contractToken;

  @override
  List<Object?> get props => [contractToken];
}

final class ServiceRequestPushTarget extends PushNavigationTarget {
  const ServiceRequestPushTarget({required this.requestToken});

  final String requestToken;

  @override
  List<Object?> get props => [requestToken];
}

final class FamilyInvitePushTarget extends PushNavigationTarget {
  const FamilyInvitePushTarget({required this.code});

  final String code;

  @override
  List<Object?> get props => [code];
}

final class AssistantInvitePushTarget extends PushNavigationTarget {
  const AssistantInvitePushTarget({required this.code});

  final String code;

  @override
  List<Object?> get props => [code];
}

final class DriverStatusPushTarget extends PushNavigationTarget {
  const DriverStatusPushTarget();
}

final class DriverDocumentsPushTarget extends PushNavigationTarget {
  const DriverDocumentsPushTarget();
}

final class HomePushTarget extends PushNavigationTarget {
  const HomePushTarget();
}

const pushTypeKey = 'type';

const pushConversationTokenKey = 'conversationToken';

const pushCounterpartNameKey = 'counterpartName';

const pushProposalTokenKey = 'proposalToken';

const pushContractTokenKey = 'contractToken';

const chatPushTypes = {'chat', 'chat_message'};

const proposalPushTypes = {
  'proposal',
  'proposta',
  'proposal_received',
  'proposal_declined',
};

const contractPushTypes = {
  'contract',
  'contrato',
  'proposal_accepted',
  'contract_document_ready',
  'contract_awaiting_driver_signature',
  'contract_signed',
  'contract_cancelled',
};

const driverStatusPushTypes = {'driver_approved', 'driver_rejected'};

/// Reads the `type` of a push without a `deeplink`: pushes sent before the API
/// started sending links, and the notification list of older accounts.
PushNavigationTarget? pushNavigationTargetFrom(Map<String, Object?> data) {
  final type = readPushString(data, pushTypeKey).toLowerCase();
  if (chatPushTypes.contains(type)) return chatPushTargetFrom(data);
  if (proposalPushTypes.contains(type)) {
    return ProposalPushTarget(
      proposalToken: readOptionalToken(data, pushProposalTokenKey),
    );
  }
  if (contractPushTypes.contains(type)) {
    return ContractPushTarget(
      contractToken: readOptionalToken(data, pushContractTokenKey),
    );
  }
  if (driverStatusPushTypes.contains(type)) {
    return const DriverStatusPushTarget();
  }
  return null;
}

ChatPushTarget? chatPushTargetFrom(Map<String, Object?> data) {
  final conversationToken = readPushString(data, pushConversationTokenKey);
  if (conversationToken.isEmpty) return null;
  return ChatPushTarget(
    conversationToken: conversationToken,
    counterpartName: readPushString(data, pushCounterpartNameKey),
  );
}

String? readOptionalToken(Map<String, Object?> data, String key) {
  final token = readPushString(data, key);
  return token.isEmpty ? null : token;
}

String readPushString(Map<String, Object?> data, String key) {
  final value = data[key];
  return value is String ? value.trim() : '';
}
