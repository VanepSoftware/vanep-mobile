import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';

abstract class AccountRepository {
  /// Sends the code that [signUp] needs to the e-mail of [form].
  Future<Result<AccountFailure, SignupCode>> requestSignupCode(SignupForm form);

  Future<Result<AccountFailure, void>> signUp(
    SignupForm form, {
    required String code,
  });

  /// Fails with an [AccountValidationFailure] listing every field already
  /// taken by another account.
  Future<Result<AccountFailure, void>> checkSignupDuplicates({
    String? email,
    String? document,
    String? phone,
  });

  Future<Result<AccountFailure, void>> completeGoogleSignup({
    required String ticket,
    required SignupForm form,
  });

  Future<Result<AccountFailure, void>> verifyEmail({
    required String email,
    required String code,
  });

  Future<Result<AccountFailure, void>> resendEmailVerification(String email);

  Future<Result<AccountFailure, void>> requestPasswordReset(String email);

  Future<Result<AccountFailure, void>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<Result<AccountFailure, void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
