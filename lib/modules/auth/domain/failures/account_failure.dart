import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

sealed class AccountFailure extends Equatable {
  const AccountFailure();

  @override
  List<Object?> get props => [];
}

class AccountValidationFailure extends AccountFailure {
  const AccountValidationFailure(this.issues);

  final Map<AccountField, AccountFieldIssue> issues;

  @override
  List<Object?> get props => [issues];
}

class InvalidCodeAccountFailure extends AccountFailure {
  const InvalidCodeAccountFailure();
}

class SignupCodeCooldownAccountFailure extends AccountFailure {
  const SignupCodeCooldownAccountFailure(this.retryAfter);

  final DateTime retryAfter;

  @override
  List<Object?> get props => [retryAfter];
}

class SignupCodeLimitAccountFailure extends AccountFailure {
  const SignupCodeLimitAccountFailure(this.retryAfter);

  final DateTime retryAfter;

  @override
  List<Object?> get props => [retryAfter];
}

class InvalidSignupTicketAccountFailure extends AccountFailure {
  const InvalidSignupTicketAccountFailure();
}

class TooManyRequestsAccountFailure extends AccountFailure {
  const TooManyRequestsAccountFailure();
}

class NetworkAccountFailure extends AccountFailure {
  const NetworkAccountFailure([this.detail]);

  final String? detail;

  @override
  List<Object?> get props => [detail];
}

class UnexpectedAccountFailure extends AccountFailure {
  const UnexpectedAccountFailure([this.detail]);

  final String? detail;

  @override
  List<Object?> get props => [detail];
}
