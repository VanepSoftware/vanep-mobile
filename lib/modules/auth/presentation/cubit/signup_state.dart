import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/google_signup_ticket.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_steps.dart';

enum SignupStatus {
  editing,
  checking,
  submitting,
  awaitingCode,
  signedIn,
  registeredWithoutSession,
}

class SignupEntry extends Equatable {
  const SignupEntry({required this.type, this.googleTicket});

  final UserType type;
  final GoogleSignupTicket? googleTicket;

  @override
  List<Object?> get props => [type, googleTicket];
}

class SignupState extends Equatable {
  const SignupState({
    required this.form,
    this.googleTicket,
    this.stepIndex = 0,
    this.status = SignupStatus.editing,
    this.issues = const {},
    this.failure,
    this.signupCode,
    this.replacesCode = false,
    this.returnsToReview = false,
    this.focusedField,
    this.isRestored = false,
  });

  final SignupForm form;
  final GoogleSignupTicket? googleTicket;
  final int stepIndex;
  final SignupStatus status;
  final Map<AccountField, AccountFieldIssue> issues;
  final AccountFailure? failure;

  final SignupCode? signupCode;

  /// [signupCode] was just sent in the place of another one.
  final bool replacesCode;

  /// The person left the review to fix something, so the step leads back to it.
  final bool returnsToReview;

  final AccountField? focusedField;

  /// Filled in from the phone, still without the password.
  final bool isRestored;

  bool get isSubmitting => status == SignupStatus.submitting;

  bool get isBusy => isSubmitting || status == SignupStatus.checking;

  bool get isAwaitingCode => status == SignupStatus.awaitingCode;

  bool get isGoogleSignup => googleTicket != null;

  List<SignupStep> get steps =>
      signupStepsFor(isDriver: form.isDriver, isGoogleSignup: isGoogleSignup);

  SignupStep get currentStep => steps[stepIndex];

  AccountField? get firstFieldToFix =>
      currentStep.fields.where(issues.containsKey).firstOrNull;

  bool get isFirstStep => stepIndex == 0;

  bool get canLeave => isFirstStep && (!returnsToReview || isRestored);

  int get reviewIndex => steps.length - 1;

  bool get isLastStep => stepIndex == reviewIndex;

  SignupState copyWith({
    SignupForm? form,
    int? stepIndex,
    SignupStatus? status,
    Map<AccountField, AccountFieldIssue>? issues,
    AccountFailure? failure,
    bool clearFailure = false,
    SignupCode? signupCode,
    bool? replacesCode,
    bool? returnsToReview,
    AccountField? focusedField,
    bool clearFocusedField = false,
    bool? isRestored,
  }) {
    return SignupState(
      form: form ?? this.form,
      googleTicket: googleTicket,
      stepIndex: stepIndex ?? this.stepIndex,
      status: status ?? this.status,
      issues: issues ?? this.issues,
      failure: clearFailure ? null : (failure ?? this.failure),
      signupCode: signupCode ?? this.signupCode,
      replacesCode: replacesCode ?? this.replacesCode,
      returnsToReview: returnsToReview ?? this.returnsToReview,
      focusedField: clearFocusedField
          ? null
          : (focusedField ?? this.focusedField),
      isRestored: isRestored ?? this.isRestored,
    );
  }

  @override
  List<Object?> get props => [
    form,
    googleTicket,
    stepIndex,
    status,
    issues,
    failure,
    signupCode,
    replacesCode,
    returnsToReview,
    focusedField,
    isRestored,
  ];
}
