import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_password.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/verify_email_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/code_resend_cooldown.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';

typedef ConfirmEmailCode = Future<Result<AccountFailure, void>> Function(
  String code,
);

/// Answers with the new code of the sign-up, or null outside of it.
typedef SendEmailCode = Future<Result<AccountFailure, SignupCode?>> Function(
  SignupCode? previous,
);

/// Confirms the e-mail of an account, or of a sign-up still without one: what
/// changes between them is how the code is confirmed and sent.
class EmailCodeVerificationCubit extends Cubit<EmailCodeVerificationState> {
  EmailCodeVerificationCubit({
    required this._confirmCode,
    required this._sendCode,
    required this._signInWithPassword,
    required this._startSession,
    required this._cooldown,
    required String email,
    required String password,
    required bool codeAlreadySent,
    SignupCode? signupCode,
  }) : super(
         EmailCodeVerificationState(
           email: email,
           password: password,
           codeAlreadySent: codeAlreadySent,
           signupCode: signupCode,
         ),
       );

  final ConfirmEmailCode _confirmCode;
  final SendEmailCode _sendCode;
  final SignInWithPassword _signInWithPassword;
  final StartSession _startSession;
  final CodeResendCooldown _cooldown;

  void updateCode(String value) {
    final digits = extractDigits(value);
    final code = digits.length > verificationCodeLength
        ? digits.substring(0, verificationCodeLength)
        : digits;
    final changed = code != state.code;
    emit(state.copyWith(code: code, clearFeedback: true));
    if (changed && code.length == verificationCodeLength && state.isEditing) {
      unawaited(verify());
    }
  }

  Future<void> verify() async {
    if (!state.canVerify) return;
    emit(
      state.copyWith(
        status: EmailCodeVerificationStatus.verifying,
        clearFeedback: true,
      ),
    );
    final result = await _confirmCode(state.code);
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => showFailure(failure),
      (_) => signInAfterVerification(),
    );
  }

  Future<void> signInAfterVerification() async {
    final result = await _signInWithPassword(
      email: state.email,
      password: state.password,
    );
    result.fold(
      (_) {
        if (!isClosed) {
          emit(state.copyWith(status: EmailCodeVerificationStatus.verified));
        }
      },
      (session) {
        if (!isClosed) {
          emit(state.copyWith(status: EmailCodeVerificationStatus.signedIn));
        }
        // The session is already saved by now, so the app must be told even
        // if the user left this screen while the sign-in was in flight.
        _startSession(session);
      },
    );
  }

  Future<void> resend() async {
    if (!state.canResend) return;
    emit(
      state.copyWith(
        status: EmailCodeVerificationStatus.resending,
        clearFeedback: true,
      ),
    );
    final result = await _sendCode(state.signupCode);
    if (isClosed) return;
    result.fold(showFailure, showSentCode);
  }

  void showSentCode(SignupCode? signupCode) {
    final wasSent = signupCode?.wasSentNow ?? true;
    emit(
      state.copyWith(
        status: EmailCodeVerificationStatus.editing,
        signupCode: signupCode,
        code: wasSent ? '' : null,
        feedback: wasSent ? const CodeResentFeedback() : null,
      ),
    );
    startResendCooldown();
  }

  void startResendCooldown() {
    _cooldown.start(until: state.signupCode?.resendAt, (secondsLeft) {
      if (isClosed) return;
      emit(state.copyWith(resendSecondsLeft: secondsLeft));
    });
  }

  void showFailure(AccountFailure failure) {
    emit(
      state.copyWith(
        status: state.isSignup && rejectsSignupFields(failure)
            ? EmailCodeVerificationStatus.rejected
            : EmailCodeVerificationStatus.editing,
        feedback: AccountFailureCodeFeedback(failure),
      ),
    );
  }

  void clearFeedback() {
    if (state.feedback == null) return;
    emit(state.copyWith(clearFeedback: true));
  }

  @override
  Future<void> close() {
    _cooldown.cancel();
    return super.close();
  }
}

/// The code is the only field on the code screen; any other has to be
/// corrected in the form.
bool rejectsSignupFields(AccountFailure failure) {
  return failure is AccountValidationFailure &&
      accountIssuesWithout(failure.issues, AccountField.code).isNotEmpty;
}
