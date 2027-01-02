enum AccountField {
  name,
  email,
  currentPassword,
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
  code;

  static AccountField? fromApi(String? raw) {
    return switch (raw) {
      'name' => AccountField.name,
      'email' => AccountField.email,
      'currentPassword' => AccountField.currentPassword,
      'password' || 'newPassword' => AccountField.password,
      'document' => AccountField.document,
      'phone' => AccountField.phone,
      'birthDate' => AccountField.birthDate,
      'gender' => AccountField.gender,
      'acceptTerms' => AccountField.acceptTerms,
      'displayName' => AccountField.displayName,
      'cnpj' => AccountField.cnpj,
      'experienceYears' => AccountField.experienceYears,
      'code' => AccountField.code,
      _ => null,
    };
  }
}

enum AccountFieldIssue {
  required,
  invalid,
  emailPlusNotAllowed,
  tooShort,
  missingUppercase,
  missingSpecialCharacter,
  mismatch,
  incorrect,
  notAccepted,
  duplicate,
  rejected,
}

Map<AccountField, AccountFieldIssue> accountIssuesWithout(
  Map<AccountField, AccountFieldIssue> issues,
  AccountField field,
) {
  if (!issues.containsKey(field)) return issues;
  return Map<AccountField, AccountFieldIssue>.from(issues)..remove(field);
}
