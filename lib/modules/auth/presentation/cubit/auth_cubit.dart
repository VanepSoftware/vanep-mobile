import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';

import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/get_current_session.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/refresh_user_profile.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_out.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._getCurrentSession,
    required this._signOut,
    required this._refreshUserProfile,
    this._sessionObserver,
    Stream<void>? sessionExpired,
  }) : super(const AuthUnknown()) {
    _sessionExpiredSubscription = sessionExpired?.listen(
      (_) => unawaited(handleSessionExpired()),
    );
  }

  final GetCurrentSession _getCurrentSession;
  final SignOut _signOut;
  final RefreshUserProfile _refreshUserProfile;
  final SessionLifecycleObserver? _sessionObserver;
  StreamSubscription<void>? _sessionExpiredSubscription;

  Future<void> checkSession() async {
    emit(const AuthUnknown());
    final result = await _getCurrentSession();
    result.fold(
      (_) => emit(const AuthUnauthenticated()),
      (session) => session == null
          ? emit(const AuthUnauthenticated())
          : startSession(session),
    );
  }

  void startSession(AuthSession session) {
    emit(AuthAuthenticated(session));
    unawaited(_sessionObserver?.onSessionStarted());
  }

  Future<void> signOut() async {
    await _sessionObserver?.onSessionEnding();
    await _signOut();
    emit(const AuthUnauthenticated());
  }

  Future<void> handleSessionExpired() async {
    if (state is! AuthAuthenticated || isClosed) return;
    await _sessionObserver?.onSessionEnding();
    if (!isClosed) emit(const AuthUnauthenticated());
  }

  void syncProfile(UserProfile profile) {
    final current = state;
    if (current is! AuthAuthenticated) return;
    emit(
      AuthAuthenticated(AuthSessionReplacingProfile(current.session, profile)),
    );
  }

  Future<void> refreshSessionProfile() async {
    if (state is! AuthAuthenticated) return;
    final result = await _refreshUserProfile();
    result.fold((_) {}, syncProfile);
  }

  @override
  Future<void> close() async {
    await _sessionExpiredSubscription?.cancel();
    return super.close();
  }
}
