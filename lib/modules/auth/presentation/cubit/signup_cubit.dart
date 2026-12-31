import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/check_signup_duplicates.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/complete_google_signup.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/remove_signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/request_signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/save_signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_google.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/google_signup_ticket.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_steps.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';

class SignupCubit extends Cubit<SignupState> {
  SignupCubit({
    required this._requestSignupCode,
    required this._checkSignupDuplicates,
    required this._completeGoogleSignup,
    required this._signInWithGoogle,
    required this._startSession,
    required this._findSignupDraft,
    required this._saveSignupDraft,
    required this._removeSignupDraft,
    required SignupEntry entry,
    this._clock = DateTime.now,
  }) : super(
         SignupState(
           form: SignupForm(type: entry.type),
           googleTicket: entry.googleTicket,
         ),
       );

  final RequestSignupCode _requestSignupCode;
  final CheckSignupDuplicates _checkSignupDuplicates;
  final CompleteGoogleSignup _completeGoogleSignup;
  final SignInWithGoogle _signInWithGoogle;
  final StartSession _startSession;
  final FindSignupDraft _findSignupDraft;
  final SaveSignupDraft _saveSignupDraft;
  final RemoveSignupDraft _removeSignupDraft;
  final DateTime Function() _clock;

  /// Brings back a sign-up that the phone interrupted, unless the person has
  /// already started another one.
  Future<void> restoreDraft() async {
    if (state.isGoogleSignup) return;
    final untouched = state;
    final draft = await _findSignupDraft(state.form.type);
    if (isClosed || draft == null || state != untouched) return;
    emit(
      state.copyWith(
        form: draft.form,
        signupCode: draft.code,
        returnsToReview: true,
        isRestored: true,
      ),
    );
  }

  void keepDraft(SignupCode code) =>
      unawaited(_saveSignupDraft(SignupDraft(form: state.form, code: code)));

  void discardDraft() {
    if (state.signupCode != null) unawaited(_removeSignupDraft());
  }

  void updateName(String value) =>
      updateForm(state.form.copyWith(name: value), AccountField.name);

  void updateEmail(String value) =>
      updateForm(state.form.copyWith(email: value), AccountField.email);

  void updatePassword(String value) =>
      updateForm(state.form.copyWith(password: value), AccountField.password);

  void updatePasswordConfirmation(String value) => updateForm(
    state.form.copyWith(passwordConfirmation: value),
    AccountField.passwordConfirmation,
  );

  void updateDocument(String value) =>
      updateForm(state.form.copyWith(document: value), AccountField.document);

  void updatePhone(String value) =>
      updateForm(state.form.copyWith(phone: value), AccountField.phone);

  void updateBirthDate(DateTime value) =>
      updateForm(state.form.copyWith(birthDate: value), AccountField.birthDate);

  void updateGender(Gender? value) => updateForm(
    state.form.copyWith(gender: value, clearGender: value == null),
    AccountField.gender,
  );

  void updateAcceptTerms(bool value) => updateForm(
    state.form.copyWith(acceptTerms: value),
    AccountField.acceptTerms,
  );

  void updateDisplayName(String value) => updateForm(
    state.form.copyWith(displayName: value),
    AccountField.displayName,
  );

  void updateCnpj(String value) =>
      updateForm(state.form.copyWith(cnpj: value), AccountField.cnpj);

  void updateExperienceYears(String value) => updateForm(
    state.form.copyWith(experienceYears: value),
    AccountField.experienceYears,
  );

  void updateForm(SignupForm form, AccountField editedField) {
    emit(
      state.copyWith(
        form: form,
        issues: accountIssuesWithout(state.issues, editedField),
      ),
    );
  }

  Future<void> nextStep() async {
    if (state.isBusy) return;
    final allIssues = state.form.validate(
      includeCredentials: !state.isGoogleSignup,
    );
    final stepIssues = issuesOfStep(allIssues, state.currentStep);
    if (stepIssues.isNotEmpty) {
      emit(state.copyWith(issues: {...state.issues, ...stepIssues}));
      return;
    }
    if (state.isLastStep) return;
    final duplicateIssues = await findDuplicatesOfStep();
    if (isClosed) return;
    if (duplicateIssues.isNotEmpty) {
      emit(
        state.copyWith(
          status: SignupStatus.editing,
          issues: {...state.issues, ...duplicateIssues},
        ),
      );
      return;
    }
    final otherIssues = issuesOutsideStep(state.issues, state.currentStep);
    final nextIndex = state.returnsToReview
        ? firstStepIndexWithIssues(state.steps, otherIssues) ??
              state.reviewIndex
        : state.stepIndex + 1;
    emit(
      state.copyWith(
        status: SignupStatus.editing,
        stepIndex: nextIndex,
        issues: otherIssues,
        returnsToReview: state.returnsToReview && nextIndex < state.reviewIndex,
        clearFocusedField: true,
        isRestored: false,
      ),
    );
  }

  /// Duplicates among the fields of the current step. Any other failure lets
  /// the user go on: sign-up checks again and reports it there.
  Future<Map<AccountField, AccountFieldIssue>> findDuplicatesOfStep() async {
    final step = state.currentStep;
    emit(state.copyWith(status: SignupStatus.checking));
    final result = await _checkSignupDuplicates(state.form, step.fields);
    return switch (result) {
      Err(error: AccountValidationFailure(:final issues)) => issuesOfStep(
        issues,
        step,
      ),
      _ => const {},
    };
  }

  void previousStep() {
    if (state.canLeave || state.isBusy) return;
    emit(
      state.copyWith(
        stepIndex: state.returnsToReview
            ? state.reviewIndex
            : state.stepIndex - 1,
        returnsToReview: false,
        clearFocusedField: true,
      ),
    );
  }

  void jumpToStep(SignupStep step) {
    if (state.isBusy) return;
    final index = state.steps.indexOf(step);
    if (index < 0 || index == state.stepIndex) return;
    emit(
      state.copyWith(
        stepIndex: index,
        returnsToReview: index < state.reviewIndex,
        clearFocusedField: true,
      ),
    );
  }

  Future<void> submit() async {
    if (state.isBusy || state.isAwaitingCode) return;
    final googleTicket = state.googleTicket;
    if (googleTicket == null) return askForCode();
    emit(state.copyWith(status: SignupStatus.submitting, clearFailure: true));
    await submitGoogleSignup(googleTicket);
  }

  /// Leads to the code screen. A code that still works for this e-mail is
  /// used again, so going back and forth sends nothing.
  Future<void> askForCode() async {
    final issues = {
      ...issuesFoundByApi(state.issues),
      ...state.form.validate(),
    };
    if (issues.isNotEmpty) return showFailure(AccountValidationFailure(issues));
    final previous = state.signupCode;
    if (previous != null && previous.isUsableFor(state.form.email, _clock())) {
      emit(
        state.copyWith(
          status: SignupStatus.awaitingCode,
          replacesCode: false,
          clearFailure: true,
        ),
      );
      keepDraft(previous);
      return;
    }
    emit(state.copyWith(status: SignupStatus.submitting, clearFailure: true));
    final result = await _requestSignupCode(state.form, previous: previous);
    if (isClosed) return;
    result.fold(showFailure, (code) {
      emit(
        state.copyWith(
          status: SignupStatus.awaitingCode,
          signupCode: code,
          replacesCode: previous != null && code.wasSentNow,
        ),
      );
      keepDraft(code);
    });
  }

  void updateSignupCode(SignupCode code) {
    if (isClosed) return;
    emit(state.copyWith(signupCode: code));
    keepDraft(code);
  }

  void returnFromCode(SignupCodeExit? exit) {
    if (isClosed) return;
    switch (exit) {
      case null:
        emit(state.copyWith(status: SignupStatus.editing));
      case CorrectEmailExit():
        emit(
          state.copyWith(
            status: SignupStatus.editing,
            stepIndex: state.steps.indexOf(SignupStep.access),
            returnsToReview: true,
            focusedField: AccountField.email,
          ),
        );
      case RejectedFieldsExit(:final issues):
        showFailure(AccountValidationFailure(issues));
    }
  }

  Future<void> submitGoogleSignup(GoogleSignupTicket googleTicket) async {
    final result = await _completeGoogleSignup(
      ticket: googleTicket.ticket,
      form: state.form,
    );
    if (isClosed) return;
    await result.fold<Future<void>>(
      (failure) async => showFailure(failure),
      (_) => signInWithGoogleAfterSignup(),
    );
  }

  Future<void> signInWithGoogleAfterSignup() async {
    final result = await _signInWithGoogle();
    result.fold(
      (_) {
        if (!isClosed) {
          emit(state.copyWith(status: SignupStatus.registeredWithoutSession));
        }
      },
      (session) {
        if (!isClosed) emit(state.copyWith(status: SignupStatus.signedIn));
        // The session is already saved by now, so the app must be told even
        // if the user left this screen while the Google sign-in was open.
        _startSession(session);
      },
    );
  }

  void showFailure(AccountFailure failure) {
    if (failure is AccountValidationFailure && failure.issues.isNotEmpty) {
      final stepIndex =
          firstStepIndexWithIssues(state.steps, failure.issues) ??
          state.stepIndex;
      emit(
        state.copyWith(
          status: SignupStatus.editing,
          issues: failure.issues,
          stepIndex: stepIndex,
          returnsToReview: stepIndex < state.reviewIndex,
        ),
      );
      return;
    }
    emit(state.copyWith(status: SignupStatus.editing, failure: failure));
  }

  void clearFailure() {
    if (state.failure == null) return;
    emit(state.copyWith(clearFailure: true));
  }
}
