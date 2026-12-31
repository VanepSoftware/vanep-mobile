import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';

class RemoveSignupDraft {
  const RemoveSignupDraft(this._repository);

  final SignupDraftRepository _repository;

  Future<void> call() => _repository.removeDraft();
}
