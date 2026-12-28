import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/decline_note.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/draft_text.dart';

enum ProposalDeclineOutcome { declined, outdated }

class ProposalDeclineState extends Equatable {
  const ProposalDeclineState({
    this.reason,
    this.note = '',
    this.isSending = false,
    this.failure,
    this.declinedProposal,
  });

  final ProposalDeclineReason? reason;

  final String note;

  final bool isSending;

  final NegotiationFailure? failure;

  final Proposal? declinedProposal;

  bool get canSend =>
      reason != null && !isSending && !isLongerThan(note, declineNoteMaxLength);

  ProposalDeclineState copyWith({
    ProposalDeclineReason? reason,
    String? note,
    bool? isSending,
    NegotiationFailure? failure,
    Proposal? declinedProposal,
  }) {
    return ProposalDeclineState(
      reason: reason ?? this.reason,
      note: note ?? this.note,
      isSending: isSending ?? false,
      failure: failure,
      declinedProposal: declinedProposal,
    );
  }

  @override
  List<Object?> get props => [
    reason,
    note,
    isSending,
    failure,
    declinedProposal,
  ];
}
