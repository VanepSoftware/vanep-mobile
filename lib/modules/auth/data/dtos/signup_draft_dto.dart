import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

part 'signup_draft_dto.freezed.dart';
part 'signup_draft_dto.g.dart';

@freezed
abstract class SignupDraftDto with _$SignupDraftDto {
  const factory SignupDraftDto({
    required DateTime savedAt,
    required UserType type,
    required String name,
    required String email,
    required String document,
    required String phone,
    required bool acceptTerms,
    required String displayName,
    required String cnpj,
    required String experienceYears,
    required String codeEmail,
    required DateTime codeExpiresAt,
    required DateTime codeResendAt,
    required bool isCodeLimited,
    DateTime? birthDate,
    Gender? gender,
  }) = _SignupDraftDto;

  const SignupDraftDto._();

  factory SignupDraftDto.fromJson(Map<String, Object?> json) =>
      _$SignupDraftDtoFromJson(json);

  factory SignupDraftDto.ofDraft(
    SignupDraft draft, {
    required DateTime savedAt,
  }) {
    final form = draft.form;
    final code = draft.code;
    return SignupDraftDto(
      savedAt: savedAt,
      type: form.type,
      name: form.name,
      email: form.email,
      document: form.document,
      phone: form.phone,
      acceptTerms: form.acceptTerms,
      displayName: form.displayName,
      cnpj: form.cnpj,
      experienceYears: form.experienceYears,
      birthDate: form.birthDate,
      gender: form.gender,
      codeEmail: code.email,
      codeExpiresAt: code.expiresAt,
      codeResendAt: code.resendAt,
      isCodeLimited: code.isLimited,
    );
  }

  SignupDraft toDraft() {
    return SignupDraft(
      form: SignupForm(
        type: type,
        name: name,
        email: email,
        document: document,
        phone: phone,
        birthDate: birthDate,
        gender: gender,
        acceptTerms: acceptTerms,
        displayName: displayName,
        cnpj: cnpj,
        experienceYears: experienceYears,
      ),
      code: SignupCode(
        email: codeEmail,
        expiresAt: codeExpiresAt,
        resendAt: codeResendAt,
        isLimited: isCodeLimited,
      ),
    );
  }
}
