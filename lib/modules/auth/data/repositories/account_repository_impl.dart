import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/account_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/account_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/user_profile_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/mappers/account_failure_mapper.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl({
    required this.remote,
    required this.profileRemote,
    this.clock = DateTime.now,
  });

  final AccountRemoteDataSource remote;
  final UserProfileRemoteDataSource profileRemote;
  final DateTime Function() clock;

  @override
  Future<Result<AccountFailure, SignupCode>> requestSignupCode(
    SignupForm form,
  ) {
    final email = form.email.trim();
    return runAccountRequest(() async {
      final response = await remote.requestSignupCode(form);
      return response.toSignupCode(email: email, now: clock());
    });
  }

  @override
  Future<Result<AccountFailure, void>> signUp(
    SignupForm form, {
    required String code,
  }) {
    return runAccountRequest(() => remote.signUp(form, code: code));
  }

  @override
  Future<Result<AccountFailure, void>> checkSignupDuplicates({
    String? email,
    String? document,
    String? phone,
  }) {
    return runAccountRequest(
      () => remote.checkSignupDuplicates(
        email: email,
        document: document,
        phone: phone,
      ),
    );
  }

  @override
  Future<Result<AccountFailure, void>> completeGoogleSignup({
    required String ticket,
    required SignupForm form,
  }) {
    return runAccountRequest(
      () => remote.completeGoogleSignup(ticket: ticket, form: form),
    );
  }

  @override
  Future<Result<AccountFailure, void>> verifyEmail({
    required String email,
    required String code,
  }) {
    return runAccountRequest(
      () => remote.verifyEmail(email: email, code: code),
    );
  }

  @override
  Future<Result<AccountFailure, void>> resendEmailVerification(String email) {
    return runAccountRequest(() => remote.resendEmailVerification(email));
  }

  @override
  Future<Result<AccountFailure, void>> requestPasswordReset(String email) {
    return runAccountRequest(() => remote.requestPasswordReset(email));
  }

  @override
  Future<Result<AccountFailure, void>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return runAccountRequest(
      () => remote.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      ),
    );
  }

  @override
  Future<Result<AccountFailure, void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return runAccountRequest(
      () => profileRemote.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }
}

Future<Result<AccountFailure, T>> runAccountRequest<T>(
  Future<T> Function() request,
) async {
  try {
    return Ok(await request());
  } on DioException catch (error) {
    return Err(mapAccountFailure(error));
  }
}
