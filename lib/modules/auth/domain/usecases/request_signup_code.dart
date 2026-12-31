import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/account_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';

/// Sends the code that confirms the e-mail of [SignupForm]. When the API asks
/// to wait, the code it sent before still stands, so that is not a failure.
class RequestSignupCode {
  const RequestSignupCode(this._repository, {this.clock = DateTime.now});

  static const Duration maxResendWait = Duration(minutes: 1);

  final AccountRepository _repository;
  final DateTime Function() clock;

  Future<Result<AccountFailure, SignupCode>> call(
    SignupForm form, {
    SignupCode? previous,
  }) async {
    final issues = form.validate();
    if (issues.isNotEmpty) return Err(AccountValidationFailure(issues));
    final result = await _repository.requestSignupCode(form);
    return switch (result) {
      Err(error: SignupCodeCooldownAccountFailure(:final retryAfter)) => Ok(
        SignupCode(
          email: form.email.trim(),
          expiresAt: expiryOfEarlierCode(form, previous, retryAfter),
          resendAt: withinMaxWait(retryAfter),
        ),
      ),
      Err(error: SignupCodeLimitAccountFailure(:final retryAfter)) => Ok(
        SignupCode(
          email: form.email.trim(),
          expiresAt: expiryOfEarlierCode(form, previous, clock()),
          resendAt: retryAfter,
          isLimited: true,
        ),
      ),
      _ => result,
    };
  }

  DateTime expiryOfEarlierCode(
    SignupForm form,
    SignupCode? previous,
    DateTime fallback,
  ) {
    return previous != null && previous.isFor(form.email)
        ? previous.expiresAt
        : fallback;
  }

  // The API answers with an instant, and the phone clock may be behind it.
  DateTime withinMaxWait(DateTime retryAfter) {
    final latest = clock().add(maxResendWait);
    return retryAfter.isAfter(latest) ? latest : retryAfter;
  }
}
