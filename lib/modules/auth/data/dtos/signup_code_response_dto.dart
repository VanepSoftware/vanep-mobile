import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';

part 'signup_code_response_dto.freezed.dart';
part 'signup_code_response_dto.g.dart';

@freezed
abstract class SignupCodeResponseDto with _$SignupCodeResponseDto {
  const factory SignupCodeResponseDto({
    required int expiresInSeconds,
    required int resendInSeconds,
  }) = _SignupCodeResponseDto;

  const SignupCodeResponseDto._();

  factory SignupCodeResponseDto.fromJson(Map<String, Object?> json) =>
      _$SignupCodeResponseDtoFromJson(json);

  SignupCode toSignupCode({required String email, required DateTime now}) {
    return SignupCode(
      email: email,
      expiresAt: now.add(Duration(seconds: expiresInSeconds)),
      resendAt: now.add(Duration(seconds: resendInSeconds)),
      wasSentNow: true,
    );
  }
}
