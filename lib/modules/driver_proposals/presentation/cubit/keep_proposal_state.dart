import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

class KeepProposalState extends Equatable {
  const KeepProposalState({
    this.isSubmitting = false,
    this.keptProposal,
    this.hasMessageFailed = false,
    this.failure,
  });

  final bool isSubmitting;

  final Proposal? keptProposal;

  final bool hasMessageFailed;

  final NegotiationFailure? failure;

  @override
  List<Object?> get props => [
    isSubmitting,
    keptProposal,
    hasMessageFailed,
    failure,
  ];
}
