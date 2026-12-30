import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/cnpj.dart';
import 'package:vanep_mobile/core/domain/cpf.dart';
import 'package:vanep_mobile/core/domain/digits.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/password_policy.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

class SignupForm extends Equatable {
  const SignupForm({
    required this.type,
    this.name = '',
    this.email = '',
    this.password = '',
    this.passwordConfirmation = '',
    this.document = '',
    this.phone = '',
    this.birthDate,
    this.gender,
    this.acceptTerms = false,
    this.displayName = '',
    this.cnpj = '',
    this.experienceYears = '',
  });

  final UserType type;
  final String name;
  final String email;
  final String password;
  final String passwordConfirmation;
  final String document;
  final String phone;
  final DateTime? birthDate;
  final Gender? gender;
  final bool acceptTerms;
  final String displayName;
  final String cnpj;
  final String experienceYears;

  bool get isDriver => type == UserType.driver;

  String get documentDigits => extractDigits(document);

  String get phoneDigits => extractDigits(phone);

  String get cnpjDigits => extractDigits(cnpj);

  int? get experienceYearsValue => int.tryParse(experienceYears.trim());

  Map<AccountField, AccountFieldIssue> validate({
    bool includeCredentials = true,
  }) {
    return {
      if (includeCredentials) ...credentialIssuesOf(this),
      ...profileIssuesOf(this),
      if (isDriver) ...driverIssuesOf(this),
    };
  }

  SignupForm copyWith({
    UserType? type,
    String? name,
    String? email,
    String? password,
    String? passwordConfirmation,
    String? document,
    String? phone,
    DateTime? birthDate,
    bool clearBirthDate = false,
    Gender? gender,
    bool clearGender = false,
    bool? acceptTerms,
    String? displayName,
    String? cnpj,
    String? experienceYears,
  }) {
    return SignupForm(
      type: type ?? this.type,
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      passwordConfirmation: passwordConfirmation ?? this.passwordConfirmation,
      document: document ?? this.document,
      phone: phone ?? this.phone,
      birthDate: clearBirthDate ? null : (birthDate ?? this.birthDate),
      gender: clearGender ? null : (gender ?? this.gender),
      acceptTerms: acceptTerms ?? this.acceptTerms,
      displayName: displayName ?? this.displayName,
      cnpj: cnpj ?? this.cnpj,
      experienceYears: experienceYears ?? this.experienceYears,
    );
  }

  @override
  List<Object?> get props => [
    type,
    name,
    email,
    password,
    passwordConfirmation,
    document,
    phone,
    birthDate,
    gender,
    acceptTerms,
    displayName,
    cnpj,
    experienceYears,
  ];
}

Map<AccountField, AccountFieldIssue> credentialIssuesOf(SignupForm form) {
  final email = form.email.trim();
  return {
    if (form.name.trim().isEmpty) AccountField.name: AccountFieldIssue.required,
    if (email.isEmpty)
      AccountField.email: AccountFieldIssue.required
    else if (!isValidEmail(email))
      AccountField.email: AccountFieldIssue.invalid
    else if (hasUnsupportedEmailPlus(email))
      AccountField.email: AccountFieldIssue.emailPlusNotAllowed,
    AccountField.password: ?passwordIssueOf(form.password),
    AccountField.passwordConfirmation: ?passwordConfirmationIssueOf(
      password: form.password,
      confirmation: form.passwordConfirmation,
    ),
  };
}

Map<AccountField, AccountFieldIssue> profileIssuesOf(SignupForm form) {
  return {
    if (form.documentDigits.isEmpty)
      AccountField.document: AccountFieldIssue.required
    else if (!isValidCpf(form.documentDigits))
      AccountField.document: AccountFieldIssue.invalid,
    if (!form.acceptTerms)
      AccountField.acceptTerms: AccountFieldIssue.notAccepted,
  };
}

Map<AccountField, AccountFieldIssue> driverIssuesOf(SignupForm form) {
  final experienceYears = form.experienceYearsValue;
  return {
    if (form.displayName.trim().isEmpty)
      AccountField.displayName: AccountFieldIssue.required,
    if (form.experienceYears.trim().isNotEmpty &&
        (experienceYears == null || experienceYears < 0))
      AccountField.experienceYears: AccountFieldIssue.invalid,
    if (!isBlankOrCompleteCnpj(form.cnpj))
      AccountField.cnpj: AccountFieldIssue.invalid,
  };
}

final RegExp emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

bool isValidEmail(String email) => emailPattern.hasMatch(email.trim());

bool hasUnsupportedEmailPlus(String email) => email.contains('+');
