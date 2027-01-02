import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/account_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/reset_password_with_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/password_policy.dart';

class ChangePassword {
  const ChangePassword(this._repository);

  final AccountRepository _repository;

  Future<Result<AccountFailure, void>> call({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    final issues = {
      if (currentPassword.isEmpty)
        AccountField.currentPassword: AccountFieldIssue.required,
      AccountField.password: ?passwordIssueOf(
        newPassword,
        minLength: PasswordResetRules.newPasswordMinLength,
      ),
      AccountField.passwordConfirmation: ?passwordConfirmationIssueOf(
        password: newPassword,
        confirmation: confirmation,
      ),
    };
    if (issues.isNotEmpty) return Err(AccountValidationFailure(issues));
    return _repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
