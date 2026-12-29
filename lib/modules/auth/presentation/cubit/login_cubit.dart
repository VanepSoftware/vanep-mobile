import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_google.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_password.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit({
    required this._signInWithPassword,
    required this._signInWithGoogle,
    required this._startSession,
    this.readLastEmail,
  }) : super(const LoginState());

  final SignInWithPassword _signInWithPassword;
  final SignInWithGoogle _signInWithGoogle;
  final StartSession _startSession;
  final Future<String?> Function()? readLastEmail;

  Future<void> loadLastEmail() async {
    final reader = readLastEmail;
    if (reader == null || state.email.isNotEmpty) return;
    final lastEmail = await reader();
    if (isClosed || lastEmail == null || lastEmail.isEmpty) return;
    if (state.email.isEmpty) {
      emit(state.copyWith(email: lastEmail));
    }
  }

  void updateEmail(String value) {
    emit(state.copyWith(email: value, clearFailure: true));
  }

  void updatePassword(String value) {
    emit(state.copyWith(password: value, clearFailure: true));
  }

  Future<void> submitPassword() async {
    if (!state.canSubmit) return;
    emit(state.copyWith(status: LoginStatus.submitting, clearFailure: true));
    final result = await _signInWithPassword(
      email: state.email.trim(),
      password: state.password,
    );
    if (isClosed) return;
    result.fold(showFailure, (session) {
      emit(state.copyWith(status: LoginStatus.editing));
      _startSession(session);
    });
  }

  Future<void> signInWithGoogle() async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(status: LoginStatus.googleSubmitting, clearFailure: true),
    );
    final result = await _signInWithGoogle();
    if (isClosed) return;
    result.fold(showFailure, (session) {
      emit(state.copyWith(status: LoginStatus.editing));
      _startSession(session);
    });
  }

  void showFailure(AuthFailure failure) {
    if (failure is CancelledAuthFailure) {
      emit(state.copyWith(status: LoginStatus.editing));
      return;
    }
    emit(state.copyWith(status: LoginStatus.editing, failure: failure));
  }

  void clearFailure() {
    if (state.failure == null) return;
    emit(state.copyWith(clearFailure: true));
  }
}
