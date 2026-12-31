import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/account_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';

class SignUp {
  const SignUp(this._repository, this._drafts);

  final AccountRepository _repository;
  final SignupDraftRepository _drafts;

  Future<Result<AccountFailure, void>> call(
    SignupForm form, {
    required String code,
  }) async {
    final issues = form.validate();
    if (issues.isNotEmpty) return Err(AccountValidationFailure(issues));
    final result = await _repository.signUp(form, code: code);
    if (result.isOk) await _drafts.removeDraft();
    return result;
  }
}
