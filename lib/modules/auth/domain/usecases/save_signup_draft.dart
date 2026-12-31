import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';

class SaveSignupDraft {
  const SaveSignupDraft(this._repository);

  final SignupDraftRepository _repository;

  Future<void> call(SignupDraft draft) => _repository.saveDraft(draft);
}
