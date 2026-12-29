import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

class SendComposedProposal {
  const SendComposedProposal({
    required this.sendProposal,
    required this.repository,
  });

  final SendProposal sendProposal;

  final ProposalDraftRepository repository;

  // Null keepsConditions leaves the kept conditions as they are.
  Future<Result<NegotiationFailure, Proposal>> call(
    ProposalDraft draft, {
    required bool? keepsConditions,
  }) async {
    final result = await sendProposal(draft);
    if (result.valueOrNull == null) return result;
    await repository.removeDraft(draft.serviceRequestToken);
    switch (keepsConditions) {
      case true:
        await repository.saveDefaultConditions(
          ProposalConditions.ofDraft(draft),
        );
      case false:
        await repository.removeDefaultConditions();
      case null:
        break;
    }
    return result;
  }
}
