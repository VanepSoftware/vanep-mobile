import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

class SaveProposalDraft {
  const SaveProposalDraft(this.repository);

  final ProposalDraftRepository repository;

  Future<void> call(ProposalDraft draft, {String? previousProposalToken}) {
    return repository.saveDraft(
      draft,
      previousProposalToken: previousProposalToken,
    );
  }
}
