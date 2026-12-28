import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

class ProposalAdjustmentState extends Equatable {
  const ProposalAdjustmentState({
    required this.form,
    required this.today,
    this.isSending = false,
    this.failure,
    this.sentProposal,
  });

  final ProposalAdjustmentForm form;

  final DateTime today;

  final bool isSending;

  final NegotiationFailure? failure;

  final Proposal? sentProposal;

  bool get canSend => !isSending && form.canBeSentOn(today);

  ProposalAdjustmentState copyWith({
    ProposalAdjustmentForm? form,
    bool? isSending,
    NegotiationFailure? failure,
    Proposal? sentProposal,
  }) {
    return ProposalAdjustmentState(
      form: form ?? this.form,
      today: today,
      isSending: isSending ?? this.isSending,
      failure: failure,
      sentProposal: sentProposal,
    );
  }

  @override
  List<Object?> get props => [form, today, isSending, failure, sentProposal];
}
