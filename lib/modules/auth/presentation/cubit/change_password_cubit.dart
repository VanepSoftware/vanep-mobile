import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/change_password.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_state.dart';

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit({required this._changePassword})
    : super(const ChangePasswordState());

  final ChangePassword _changePassword;

  void updateCurrentPassword(String value) {
    emit(
      state.copyWith(
        currentPassword: value,
        issues: accountIssuesWithout(
          state.issues,
          AccountField.currentPassword,
        ),
      ),
    );
  }

  void updateNewPassword(String value) {
    emit(
      state.copyWith(
        newPassword: value,
        issues: accountIssuesWithout(state.issues, AccountField.password),
      ),
    );
  }

  void updateConfirmation(String value) {
    emit(
      state.copyWith(
        confirmation: value,
        issues: accountIssuesWithout(
          state.issues,
          AccountField.passwordConfirmation,
        ),
      ),
    );
  }

  Future<void> submit() async {
    if (!state.canSubmit) return;
    emit(
      state.copyWith(status: ChangePasswordStatus.submitting, issues: const {}),
    );
    final result = await _changePassword(
      currentPassword: state.currentPassword,
      newPassword: state.newPassword,
      confirmation: state.confirmation,
    );
    if (isClosed) return;
    result.fold(
      showFailure,
      (_) => emit(state.copyWith(status: ChangePasswordStatus.completed)),
    );
  }

  void showFailure(AccountFailure failure) {
    if (failure is AccountValidationFailure && failure.issues.isNotEmpty) {
      emit(
        state.copyWith(
          status: ChangePasswordStatus.editing,
          issues: failure.issues,
        ),
      );
      return;
    }
    emit(
      state.copyWith(status: ChangePasswordStatus.editing, failure: failure),
    );
  }
}
