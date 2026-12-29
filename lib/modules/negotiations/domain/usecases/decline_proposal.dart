import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/repositories/client_negotiation_repository.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';

class DeclineProposal {
  const DeclineProposal(this.repository);

  final ClientNegotiationRepository repository;

  Future<Result<NegotiationFailure, Proposal>> call(
    String token,
    ProposalDeclineReason reason, {
    String note = '',
  }) {
    return repository.declineProposal(token, reason, note: note);
  }
}
