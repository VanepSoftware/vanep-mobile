import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/profile_edit_failure.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';

import '../../../core/session/session_mocks.dart';

import '../auth_fixtures.dart';
import '../auth_mocks.dart';
import 'auth_presentation_mocks.dart';

void main() {
  late MockGetCurrentSession getCurrentSession;
  late MockSignOut signOut;
  late MockRefreshUserProfile refreshUserProfile;

  final session = FakeAuthSession();

  setUpAll(registerAuthFallbacks);

  setUp(() {
    getCurrentSession = MockGetCurrentSession();
    signOut = MockSignOut();
    refreshUserProfile = MockRefreshUserProfile();
  });

  AuthCubit buildCubit() => AuthCubit(
    getCurrentSession: getCurrentSession,
    signOut: signOut,
    refreshUserProfile: refreshUserProfile,
  );

  group('checkSession', () {
    blocTest<AuthCubit, AuthState>(
      'emits authenticated when a session is restored',
      setUp: () =>
          when(getCurrentSession.call)
              .thenAnswer((_) async => Ok<AuthFailure, AuthSession?>(session)),
      build: buildCubit,
      act: (cubit) => cubit.checkSession(),
      expect: () => [const AuthUnknown(), AuthAuthenticated(session)],
    );

    blocTest<AuthCubit, AuthState>(
      'emits unauthenticated when there is no session',
      setUp: () => when(getCurrentSession.call)
          .thenAnswer((_) async => const Ok<AuthFailure, AuthSession?>(null)),
      build: buildCubit,
      act: (cubit) => cubit.checkSession(),
      expect: () => [const AuthUnknown(), const AuthUnauthenticated()],
    );
  });

  blocTest<AuthCubit, AuthState>(
    'startSession emits authenticated with the given session',
    build: buildCubit,
    seed: () => const AuthUnauthenticated(),
    act: (cubit) => cubit.startSession(session),
    expect: () => [AuthAuthenticated(session)],
  );

  blocTest<AuthCubit, AuthState>(
    'signOut emits unauthenticated',
    setUp: () =>
        when(signOut.call)
            .thenAnswer((_) async => const Ok<AuthFailure, void>(null)),
    build: buildCubit,
    act: (cubit) => cubit.signOut(),
    expect: () => [const AuthUnauthenticated()],
  );

  blocTest<AuthCubit, AuthState>(
    'syncProfile replaces profile on authenticated session',
    build: buildCubit,
    seed: () => AuthAuthenticated(session),
    act: (cubit) => cubit.syncProfile(
      const FakeUserProfile(name: 'Maria Silva', pendingEmail: 'n@vanep.com'),
    ),
    expect: () => [
      isA<AuthAuthenticated>().having(
        (state) => state.session.profile.name,
        'name',
        'Maria Silva',
      ),
    ],
    verify: (cubit) {
      final state = cubit.state as AuthAuthenticated;
      expect(state.session.accessToken, session.accessToken);
      expect(state.session.profile.pendingEmail, 'n@vanep.com');
    },
  );

  blocTest<AuthCubit, AuthState>(
    'syncProfile is a no-op when unauthenticated',
    build: buildCubit,
    seed: () => const AuthUnauthenticated(),
    act: (cubit) => cubit.syncProfile(const FakeUserProfile(name: 'X')),
    expect: () => <AuthState>[],
  );

  group('refreshSessionProfile', () {
    blocTest<AuthCubit, AuthState>(
      'syncs profile when refresh succeeds',
      setUp: () => when(refreshUserProfile.call).thenAnswer(
        (_) async => const Ok<ProfileEditFailure, UserProfile>(
          FakeUserProfile(name: 'Atualizado', pendingEmail: 'n@vanep.com'),
        ),
      ),
      build: buildCubit,
      seed: () => AuthAuthenticated(session),
      act: (cubit) => cubit.refreshSessionProfile(),
      expect: () => [
        isA<AuthAuthenticated>().having(
          (state) => state.session.profile.name,
          'name',
          'Atualizado',
        ),
      ],
      verify: (cubit) {
        final state = cubit.state as AuthAuthenticated;
        expect(state.session.accessToken, session.accessToken);
        expect(state.session.profile.pendingEmail, 'n@vanep.com');
      },
    );

    blocTest<AuthCubit, AuthState>(
      'soft-fails and keeps current session when refresh fails',
      setUp: () => when(refreshUserProfile.call).thenAnswer(
        (_) async => const Err<ProfileEditFailure, UserProfile>(
          NetworkProfileEditFailure('offline'),
        ),
      ),
      build: buildCubit,
      seed: () => AuthAuthenticated(session),
      act: (cubit) => cubit.refreshSessionProfile(),
      expect: () => <AuthState>[],
      verify: (cubit) {
        expect(cubit.state, AuthAuthenticated(session));
        verify(refreshUserProfile.call).called(1);
      },
    );

    blocTest<AuthCubit, AuthState>(
      'is a no-op when unauthenticated',
      setUp: () => when(refreshUserProfile.call).thenAnswer(
        (_) async => const Ok<ProfileEditFailure, UserProfile>(
          FakeUserProfile(name: 'X'),
        ),
      ),
      build: buildCubit,
      seed: () => const AuthUnauthenticated(),
      act: (cubit) => cubit.refreshSessionProfile(),
      expect: () => <AuthState>[],
      verify: (_) {
        verifyNever(refreshUserProfile.call);
      },
    );
  });

  group('session lifecycle observer', () {
    late MockSessionLifecycleObserver sessionObserver;
    final calls = <String>[];

    setUp(() {
      calls.clear();
      sessionObserver = MockSessionLifecycleObserver();
      when(sessionObserver.onSessionStarted).thenAnswer((_) async {});
      when(sessionObserver.onSessionEnding).thenAnswer((_) async {
        calls.add('onSessionEnding');
      });
      when(signOut.call).thenAnswer((_) async {
        calls.add('signOut');
        return const Ok<AuthFailure, void>(null);
      });
    });

    AuthCubit buildObservedCubit() => AuthCubit(
      getCurrentSession: getCurrentSession,
      signOut: signOut,
      refreshUserProfile: refreshUserProfile,
      sessionObserver: sessionObserver,
    );

    blocTest<AuthCubit, AuthState>(
      'startSession notifies that the session started',
      build: buildObservedCubit,
      act: (cubit) => cubit.startSession(session),
      verify: (_) => verify(sessionObserver.onSessionStarted).called(1),
    );

    blocTest<AuthCubit, AuthState>(
      'a restored session notifies that the session started',
      setUp: () =>
          when(getCurrentSession.call)
              .thenAnswer((_) async => Ok<AuthFailure, AuthSession?>(session)),
      build: buildObservedCubit,
      act: (cubit) => cubit.checkSession(),
      verify: (_) => verify(sessionObserver.onSessionStarted).called(1),
    );

    blocTest<AuthCubit, AuthState>(
      'no session does not notify',
      setUp: () => when(getCurrentSession.call)
          .thenAnswer((_) async => const Ok<AuthFailure, AuthSession?>(null)),
      build: buildObservedCubit,
      act: (cubit) => cubit.checkSession(),
      verify: (_) => verifyNever(sessionObserver.onSessionStarted),
    );

    blocTest<AuthCubit, AuthState>(
      'signOut ends the observed session before revoking the tokens',
      build: buildObservedCubit,
      seed: () => AuthAuthenticated(session),
      act: (cubit) => cubit.signOut(),
      expect: () => [const AuthUnauthenticated()],
      verify: (_) => expect(calls, ['onSessionEnding', 'signOut']),
    );

    test(
      'sessionExpired stream ends observed session and logs out',
      () async {
        final expired = StreamController<void>.broadcast();
        addTearDown(expired.close);
        final cubit = AuthCubit(
          getCurrentSession: getCurrentSession,
          signOut: signOut,
          refreshUserProfile: refreshUserProfile,
          sessionObserver: sessionObserver,
          sessionExpired: expired.stream,
        );
        addTearDown(cubit.close);

        cubit.startSession(session);
        expired.add(null);
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state, const AuthUnauthenticated());
        expect(calls, ['onSessionEnding']);
      },
    );

    blocTest<AuthCubit, AuthState>(
      'handleSessionExpired is a no-op when unauthenticated',
      build: buildObservedCubit,
      seed: () => const AuthUnauthenticated(),
      act: (cubit) => cubit.handleSessionExpired(),
      expect: () => <AuthState>[],
      verify: (_) => verifyNever(sessionObserver.onSessionEnding),
    );
  });
}
