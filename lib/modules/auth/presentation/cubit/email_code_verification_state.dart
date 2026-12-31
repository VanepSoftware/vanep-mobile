import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/verify_email_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';

enum EmailCodeVerificationStatus {
  editing,
  verifying,
  resending,
  rejected,
  verified,
  signedIn,
}

sealed class CodeFeedback extends Equatable {
  const CodeFeedback();

  @override
  List<Object?> get props => [];
}

class CodeResentFeedback extends CodeFeedback {
  const CodeResentFeedback();
}

class AccountFailureCodeFeedback extends CodeFeedback {
  const AccountFailureCodeFeedback(this.failure);

  final AccountFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// Why the code screen gave way to the sign-up form.
sealed class SignupCodeExit extends Equatable {
  const SignupCodeExit();

  @override
  List<Object?> get props => [];
}

class CorrectEmailExit extends SignupCodeExit {
  const CorrectEmailExit();
}

class RejectedFieldsExit extends SignupCodeExit {
  const RejectedFieldsExit(this.issues);

  final Map<AccountField, AccountFieldIssue> issues;

  @override
  List<Object?> get props => [issues];
}

/// The sign-up that waits for the code, while there is no account.
class PendingSignup extends Equatable {
  const PendingSignup({required this.form, required this.code});

  final SignupForm form;
  final SignupCode code;

  @override
  List<Object?> get props => [form, code];
}

class EmailCodeVerificationRequest extends Equatable {
  const EmailCodeVerificationRequest({
    required this.email,
    required this.password,
    required this.codeAlreadySent,
    this.pendingSignup,
  });

  EmailCodeVerificationRequest.ofSignup(PendingSignup signup)
    : this(
        email: signup.code.email,
        password: signup.form.password,
        codeAlreadySent: true,
        pendingSignup: signup,
      );

  final String email;
  final String password;
  final bool codeAlreadySent;
  final PendingSignup? pendingSignup;

  @override
  List<Object?> get props => [email, password, codeAlreadySent, pendingSignup];
}

class EmailCodeVerificationState extends Equatable {
  const EmailCodeVerificationState({
    required this.email,
    required this.password,
    this.codeAlreadySent = true,
    this.signupCode,
    this.code = '',
    this.status = EmailCodeVerificationStatus.editing,
    this.resendSecondsLeft = 0,
    this.feedback,
  });

  final String email;
  final String password;
  final bool codeAlreadySent;

  /// Null when the account already exists.
  final SignupCode? signupCode;
  final String code;
  final EmailCodeVerificationStatus status;
  final int resendSecondsLeft;
  final CodeFeedback? feedback;

  bool get isEditing => status == EmailCodeVerificationStatus.editing;

  bool get isSignup => signupCode != null;

  /// Asks for the wait of hours, not for the one between two codes.
  bool get isLimited =>
      (signupCode?.isLimited ?? false) && resendSecondsLeft > 0;

  bool get isVerifying => status == EmailCodeVerificationStatus.verifying;

  bool get canVerify => isEditing && code.length == verificationCodeLength;

  bool get canResend => isEditing && resendSecondsLeft <= 0;

  EmailCodeVerificationState copyWith({
    SignupCode? signupCode,
    String? code,
    EmailCodeVerificationStatus? status,
    int? resendSecondsLeft,
    CodeFeedback? feedback,
    bool clearFeedback = false,
  }) {
    return EmailCodeVerificationState(
      email: email,
      password: password,
      codeAlreadySent: codeAlreadySent,
      signupCode: signupCode ?? this.signupCode,
      code: code ?? this.code,
      status: status ?? this.status,
      resendSecondsLeft: resendSecondsLeft ?? this.resendSecondsLeft,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
    );
  }

  @override
  List<Object?> get props => [
    email,
    password,
    codeAlreadySent,
    signupCode,
    code,
    status,
    resendSecondsLeft,
    feedback,
  ];
}
