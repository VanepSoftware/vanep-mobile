import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

class FindSignupDraft {
  const FindSignupDraft(this._repository);

  final SignupDraftRepository _repository;

  Future<SignupDraft?> call(UserType type) => _repository.findDraft(type);
}
