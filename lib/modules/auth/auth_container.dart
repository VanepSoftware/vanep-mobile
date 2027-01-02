import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/core/network/auth_interceptor.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/session/composite_session_lifecycle_observer.dart';
import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/usecases/list_cities.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/usecases/list_states.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/usecases/lookup_cep.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/account_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/auth_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/google_id_token_source.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/oauth_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/personal_address_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/signup_draft_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/user_profile_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/repositories/account_repository_impl.dart';
import 'package:vanep_mobile/modules/auth/data/repositories/signup_draft_repository_impl.dart';
import 'package:vanep_mobile/modules/auth/data/repositories/auth_repository_impl.dart';
import 'package:vanep_mobile/modules/auth/data/repositories/personal_address_repository_impl.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/auth_session.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/account_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/auth_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/personal_address_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/change_password.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/complete_google_signup.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/delete_my_personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_my_personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/get_current_session.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/patch_user_profile.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/refresh_user_profile.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/request_email_change.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/request_password_reset.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/remove_signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/request_signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/save_signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/resend_email_verification_code.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/reset_password_with_code.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_google.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_in_with_password.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_out.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/check_signup_duplicates.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_up.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/upsert_my_personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/verify_email_code.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/code_resend_cooldown.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/personal_data_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';

void registerAuthDependencies(
  GetIt getIt, {
  required FlutterSecureStorage secureStorage,
}) {
  final environment = getIt<Environment>();
  final oauthDio = DioClient.create(environment.authBaseUrl);

  final sessionObservers = CompositeSessionLifecycleObserver();

  getIt
    ..registerSingleton<CompositeSessionLifecycleObserver>(sessionObservers)
    ..registerSingleton<SessionLifecycleObserver>(sessionObservers)
    ..registerSingleton<OAuthRemoteDataSource>(
      OAuthRemoteDataSource(dio: oauthDio, environment: environment),
    )
    ..registerSingleton<AuthLocalDataSource>(AuthLocalDataSource(secureStorage))
    ..registerSingleton<SignupDraftRepository>(
      SignupDraftRepositoryImpl(SignupDraftLocalDataSource(secureStorage)),
    )
    ..registerFactory<FindSignupDraft>(
      () => FindSignupDraft(getIt<SignupDraftRepository>()),
    )
    ..registerFactory<SaveSignupDraft>(
      () => SaveSignupDraft(getIt<SignupDraftRepository>()),
    )
    ..registerFactory<RemoveSignupDraft>(
      () => RemoveSignupDraft(getIt<SignupDraftRepository>()),
    )
    ..registerFactory<RequestSignupCode>(
      () => RequestSignupCode(getIt<AccountRepository>()),
    )
    ..registerFactory<SignUp>(
      () => SignUp(getIt<AccountRepository>(), getIt<SignupDraftRepository>()),
    )
    ..registerFactory<CheckSignupDuplicates>(
      () => CheckSignupDuplicates(getIt<AccountRepository>()),
    )
    ..registerFactory<VerifyEmailCode>(
      () => VerifyEmailCode(getIt<AccountRepository>()),
    )
    ..registerFactory<ResendEmailVerificationCode>(
      () => ResendEmailVerificationCode(getIt<AccountRepository>()),
    )
    ..registerFactoryParam<
      EmailCodeVerificationCubit,
      EmailCodeVerificationRequest,
      StartSession
    >(
      (request, startSession) =>
          buildEmailCodeVerificationCubit(getIt, request, startSession),
    )
    ..registerFactory<RequestPasswordReset>(
      () => RequestPasswordReset(getIt<AccountRepository>()),
    )
    ..registerFactory<ResetPasswordWithCode>(
      () => ResetPasswordWithCode(getIt<AccountRepository>()),
    )
    ..registerFactoryParam<PasswordResetCubit, String, void>(
      (initialEmail, _) => PasswordResetCubit(
        requestPasswordReset: getIt<RequestPasswordReset>(),
        resetPasswordWithCode: getIt<ResetPasswordWithCode>(),
        cooldown: CodeResendCooldown(),
        initialEmail: initialEmail,
      ),
    )
    ..registerFactory<ChangePassword>(
      () => ChangePassword(getIt<AccountRepository>()),
    )
    ..registerFactory<ChangePasswordCubit>(
      () => ChangePasswordCubit(changePassword: getIt<ChangePassword>()),
    )
    ..registerFactory<CompleteGoogleSignup>(
      () => CompleteGoogleSignup(getIt<AccountRepository>()),
    )
    ..registerFactoryParam<SignupCubit, SignupEntry, StartSession>(
      (entry, startSession) => SignupCubit(
        requestSignupCode: getIt<RequestSignupCode>(),
        checkSignupDuplicates: getIt<CheckSignupDuplicates>(),
        completeGoogleSignup: getIt<CompleteGoogleSignup>(),
        signInWithGoogle: getIt<SignInWithGoogle>(),
        startSession: startSession,
        findSignupDraft: getIt<FindSignupDraft>(),
        saveSignupDraft: getIt<SaveSignupDraft>(),
        removeSignupDraft: getIt<RemoveSignupDraft>(),
        entry: entry,
      )..restoreDraft(),
    );

  getIt
    ..registerSingleton<AccessTokenSource>(buildSessionAccessTokenSource(getIt))
    ..registerSingleton<Dio>(
      _buildAuthenticatedDio(getIt, environment),
      instanceName: authenticatedDioName,
    );

  getIt
    ..registerSingleton<UserProfileRemoteDataSource>(
      UserProfileRemoteDataSource(
        dio: getIt<Dio>(instanceName: authenticatedDioName),
        environment: environment,
      ),
    )
    ..registerSingleton<AccountRepository>(
      AccountRepositoryImpl(
        remote: AccountRemoteDataSource(
          dio: oauthDio,
          environment: environment,
        ),
        profileRemote: getIt<UserProfileRemoteDataSource>(),
      ),
    )
    ..registerSingleton<AuthRepository>(
      AuthRepositoryImpl(
        remote: getIt<OAuthRemoteDataSource>(),
        profileRemote: getIt<UserProfileRemoteDataSource>(),
        local: getIt<AuthLocalDataSource>(),
        googleIdTokens: GoogleSignInIdTokenSource(
          googleSignIn: GoogleSignIn.instance,
          serverClientId: environment.googleServerClientId,
          clientId: defaultTargetPlatform == TargetPlatform.iOS
              ? environment.googleIosClientId
              : '',
        ),
      ),
    )
    ..registerFactory<GetCurrentSession>(
      () => GetCurrentSession(getIt<AuthRepository>()),
    )
    ..registerFactory<SignInWithPassword>(
      () => SignInWithPassword(getIt<AuthRepository>()),
    )
    ..registerFactory<SignInWithGoogle>(
      () => SignInWithGoogle(getIt<AuthRepository>()),
    )
    ..registerFactoryParam<LoginCubit, StartSession, void>(
      (startSession, _) => LoginCubit(
        signInWithPassword: getIt<SignInWithPassword>(),
        signInWithGoogle: getIt<SignInWithGoogle>(),
        startSession: startSession,
        readLastEmail: getIt<AuthRepository>().lastSignedInEmail,
      )..loadLastEmail(),
    )
    ..registerFactory<SignOut>(() => SignOut(getIt<AuthRepository>()))
    ..registerFactory<RefreshUserProfile>(
      () => RefreshUserProfile(getIt<AuthRepository>()),
    )
    ..registerFactory<PatchUserProfile>(
      () => PatchUserProfile(getIt<AuthRepository>()),
    )
    ..registerFactory<RequestEmailChange>(
      () => RequestEmailChange(getIt<AuthRepository>()),
    )
    ..registerSingleton<PersonalAddressRemoteDataSource>(
      PersonalAddressRemoteDataSource(
        dio: getIt<Dio>(instanceName: authenticatedDioName),
        environment: environment,
      ),
    )
    ..registerSingleton<PersonalAddressRepository>(
      PersonalAddressRepositoryImpl(
        remote: getIt<PersonalAddressRemoteDataSource>(),
      ),
    )
    ..registerFactory<FindMyPersonalAddress>(
      () => FindMyPersonalAddress(getIt<PersonalAddressRepository>()),
    )
    ..registerFactory<UpsertMyPersonalAddress>(
      () => UpsertMyPersonalAddress(getIt<PersonalAddressRepository>()),
    )
    ..registerFactory<DeleteMyPersonalAddress>(
      () => DeleteMyPersonalAddress(getIt<PersonalAddressRepository>()),
    )
    ..registerFactoryParam<PersonalDataCubit, SyncProfile, void>(
      (syncProfile, _) => PersonalDataCubit(
        refreshUserProfile: getIt<RefreshUserProfile>(),
        patchUserProfile: getIt<PatchUserProfile>(),
        requestEmailChange: getIt<RequestEmailChange>(),
        findMyPersonalAddress: getIt<FindMyPersonalAddress>(),
        upsertMyPersonalAddress: getIt<UpsertMyPersonalAddress>(),
        deleteMyPersonalAddress: getIt<DeleteMyPersonalAddress>(),
        lookupCep: getIt<LookupCep>(),
        listStates: getIt<ListStates>(),
        listCities: getIt<ListCities>(),
        syncProfile: syncProfile,
      ),
    )
    ..registerFactory<AuthCubit>(
      () => AuthCubit(
        getCurrentSession: getIt<GetCurrentSession>(),
        signOut: getIt<SignOut>(),
        refreshUserProfile: getIt<RefreshUserProfile>(),
        sessionObserver: getIt<SessionLifecycleObserver>(),
        sessionExpired: getIt<AuthRepository>().onSessionExpired,
      ),
    );
}

EmailCodeVerificationCubit buildEmailCodeVerificationCubit(
  GetIt getIt,
  EmailCodeVerificationRequest request,
  StartSession startSession,
) {
  final signup = request.pendingSignup;
  return EmailCodeVerificationCubit(
    confirmCode: signup == null
        ? (code) => getIt<VerifyEmailCode>()(email: request.email, code: code)
        : (code) => getIt<SignUp>()(signup.form, code: code),
    sendCode: signup == null
        ? (_) async {
            final result = await getIt<ResendEmailVerificationCode>()(
              request.email,
            );
            return result.fold(Err.new, (_) => const Ok(null));
          }
        : (previous) =>
              getIt<RequestSignupCode>()(signup.form, previous: previous),
    signInWithPassword: getIt<SignInWithPassword>(),
    startSession: startSession,
    cooldown: CodeResendCooldown(),
    email: request.email,
    password: request.password,
    codeAlreadySent: request.codeAlreadySent,
    signupCode: signup?.code,
  );
}

AccessTokenSource buildSessionAccessTokenSource(GetIt getIt) {
  return AccessTokenSource(
    readAccessToken: () async {
      final stored = await getIt<AuthLocalDataSource>().readSession();
      if (stored == null) return null;
      if (!stored.isExpired(DateTime.now())) return stored.accessToken;
      final refreshed = await getIt<AuthRepository>().refreshSession();
      return switch (refreshed) {
        Ok(:final value) => value?.accessToken,
        Err() => stored.accessToken,
      };
    },
    refreshAccessToken: () async {
      final previous = await getIt<AuthLocalDataSource>().readSession();
      final result = await getIt<AuthRepository>().refreshSession();
      return switch (result) {
        Ok(:final value)
            when value != null &&
                (previous == null ||
                    value.accessToken != previous.accessToken ||
                    !value.isExpired(DateTime.now())) =>
          value.accessToken,
        _ => null,
      };
    },
  );
}

Dio _buildAuthenticatedDio(GetIt getIt, Environment environment) {
  final tokens = getIt<AccessTokenSource>();
  final dio = DioClient.create(environment.authBaseUrl);
  dio.interceptors.add(
    AuthInterceptor(
      readAccessToken: tokens.readAccessToken,
      refreshAccessToken: tokens.refreshAccessToken,
      retryClient: DioClient.create(environment.authBaseUrl),
    ),
  );
  return dio;
}
