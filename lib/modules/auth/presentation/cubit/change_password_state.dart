import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

enum ChangePasswordStatus { editing, submitting, completed }

class ChangePasswordState extends Equatable {
  const ChangePasswordState({
    this.currentPassword = '',
    this.newPassword = '',
    this.confirmation = '',
    this.status = ChangePasswordStatus.editing,
    this.issues = const {},
    this.failure,
  });

  final String currentPassword;
  final String newPassword;
  final String confirmation;
  final ChangePasswordStatus status;
  final Map<AccountField, AccountFieldIssue> issues;
  final AccountFailure? failure;

  bool get isSubmitting => status == ChangePasswordStatus.submitting;

  bool get canSubmit =>
      status == ChangePasswordStatus.editing &&
      currentPassword.isNotEmpty &&
      newPassword.isNotEmpty &&
      confirmation.isNotEmpty;

  AccountField? get firstFieldToFix => const [
    AccountField.currentPassword,
    AccountField.password,
    AccountField.passwordConfirmation,
  ].where(issues.containsKey).firstOrNull;

  /// The failure is shown once, so every change drops it unless given again.
  ChangePasswordState copyWith({
    String? currentPassword,
    String? newPassword,
    String? confirmation,
    ChangePasswordStatus? status,
    Map<AccountField, AccountFieldIssue>? issues,
    AccountFailure? failure,
  }) {
    return ChangePasswordState(
      currentPassword: currentPassword ?? this.currentPassword,
      newPassword: newPassword ?? this.newPassword,
      confirmation: confirmation ?? this.confirmation,
      status: status ?? this.status,
      issues: issues ?? this.issues,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [
    currentPassword,
    newPassword,
    confirmation,
    status,
    issues,
    failure,
  ];
}
