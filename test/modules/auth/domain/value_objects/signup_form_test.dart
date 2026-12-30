import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/password_policy.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

import '../../account_fixtures.dart';

void main() {
  group('isValidEmail', () {
    test('accepts a common address and rejects malformed ones', () {
      expect(isValidEmail('ana@vanep.com.br'), isTrue);
      expect(isValidEmail('ana+legacy@vanep.com.br'), isTrue);
      expect(isValidEmail('ana@vanep'), isFalse);
      expect(isValidEmail('ana vanep.com'), isFalse);
    });
  });

  group('hasUnsupportedEmailPlus', () {
    test('detects plus addressing in account emails', () {
      expect(hasUnsupportedEmailPlus('ana+vanep@gmail.com'), isTrue);
      expect(hasUnsupportedEmailPlus('ana@gmail.com'), isFalse);
    });
  });

  group('parsed values', () {
    test('keeps only digits of document, phone and CNPJ', () {
      expect(validDriverSignupForm.documentDigits, '52998224725');
      expect(validDriverSignupForm.phoneDigits, '11999990000');
      expect(validDriverSignupForm.cnpjDigits, '11222333000181');
      expect(validDriverSignupForm.experienceYearsValue, 7);
    });
  });

  group('validate', () {
    test('a complete client form has no issues', () {
      expect(validClientSignupForm.validate(), isEmpty);
    });

    test('a complete driver form has no issues', () {
      expect(validDriverSignupForm.validate(), isEmpty);
    });

    test('an empty form reports every required field', () {
      const form = SignupForm(type: UserType.driver);

      expect(form.validate(), {
        AccountField.name: AccountFieldIssue.required,
        AccountField.email: AccountFieldIssue.required,
        AccountField.password: AccountFieldIssue.required,
        AccountField.passwordConfirmation: AccountFieldIssue.required,
        AccountField.document: AccountFieldIssue.required,
        AccountField.displayName: AccountFieldIssue.required,
        AccountField.acceptTerms: AccountFieldIssue.notAccepted,
      });
    });

    test('reports malformed values', () {
      final form = validDriverSignupForm.copyWith(
        email: 'ana@',
        password: '12345',
        passwordConfirmation: '12345',
        document: '52998224726',
        experienceYears: 'dez',
      );

      expect(form.validate(), {
        AccountField.email: AccountFieldIssue.invalid,
        AccountField.password: AccountFieldIssue.tooShort,
        AccountField.document: AccountFieldIssue.invalid,
        AccountField.experienceYears: AccountFieldIssue.invalid,
      });
    });

    test('rejects signup email containing plus sign', () {
      final form = validClientSignupForm.copyWith(email: 'ana+vanep@gmail.com');

      expect(form.validate(), {
        AccountField.email: AccountFieldIssue.emailPlusNotAllowed,
      });
    });

    test('driver fields are ignored for other account types', () {
      final form = validClientSignupForm.copyWith(experienceYears: 'abc');

      expect(form.validate(), isEmpty);
    });

    test('a driver without CNPJ has no issues', () {
      final form = validDriverSignupForm.copyWith(cnpj: '  ');

      expect(form.validate(), isEmpty);
    });

    test('a filled CNPJ must have 14 digits', () {
      for (final cnpj in ['11.222.333/0001', '11.222.333/0001-811', 'abc']) {
        expect(validDriverSignupForm.copyWith(cnpj: cnpj).validate(), {
          AccountField.cnpj: AccountFieldIssue.invalid,
        });
      }
    });

    test('the CNPJ is ignored for other account types', () {
      final form = validClientSignupForm.copyWith(cnpj: '123');

      expect(form.validate(), isEmpty);
    });

    test('a driver needs a display name even when coming from Google', () {
      final form = validDriverSignupForm.copyWith(displayName: '   ');

      expect(form.validate(includeCredentials: false), {
        AccountField.displayName: AccountFieldIssue.required,
      });
    });

    test('credentials are skipped when the account comes from Google', () {
      final form = validClientSignupForm.copyWith(
        name: '',
        email: '',
        password: '',
      );

      expect(form.validate(includeCredentials: false), isEmpty);
    });
  });

  group('AccountField.fromApi', () {
    test('maps API field names, including aliases', () {
      expect(AccountField.fromApi('document'), AccountField.document);
      expect(AccountField.fromApi('newPassword'), AccountField.password);
      expect(AccountField.fromApi('basePrice'), isNull);
      expect(AccountField.fromApi('driverFieldsComplete'), isNull);
      expect(AccountField.fromApi('unknown'), isNull);
      expect(AccountField.fromApi(null), isNull);
    });
  });

  group('password policy', () {
    test('each requirement is checked on its own', () {
      expect(PasswordRequirement.minLength.isMetBy('Ab@12'), isFalse);
      expect(PasswordRequirement.minLength.isMetBy('Ab@123'), isTrue);
      expect(PasswordRequirement.uppercaseLetter.isMetBy('secret@1'), isFalse);
      expect(PasswordRequirement.uppercaseLetter.isMetBy('Ásecret'), isTrue);
      expect(PasswordRequirement.specialCharacter.isMetBy('Secret12'), isFalse);
      expect(
        PasswordRequirement.specialCharacter.isMetBy('Senha com espaco'),
        isFalse,
      );
      expect(PasswordRequirement.specialCharacter.isMetBy('Secret.1'), isTrue);
    });

    test('the minimum length can be raised, as the reset does', () {
      expect(
        PasswordRequirement.minLength.isMetBy('Ab@1234', minLength: 8),
        isFalse,
      );
      expect(
        PasswordRequirement.minLength.isMetBy('Ab@12345', minLength: 8),
        isTrue,
      );
      expect(
        passwordIssueOf('Ab@1234', minLength: 8),
        AccountFieldIssue.tooShort,
      );
      expect(
        passwordIssueOf('abcdefgh', minLength: 8),
        AccountFieldIssue.missingUppercase,
      );
      expect(
        passwordIssueOf('Abcdefgh', minLength: 8),
        AccountFieldIssue.missingSpecialCharacter,
      );
      expect(passwordIssueOf('Abcdef@h', minLength: 8), isNull);
      expect(passwordIssueOf('Ab@123'), isNull);
    });

    test('a password without uppercase or special character is rejected', () {
      expect(
        validClientSignupForm
            .copyWith(password: 'secret@1', passwordConfirmation: 'secret@1')
            .validate()[AccountField.password],
        AccountFieldIssue.missingUppercase,
      );
      expect(
        validClientSignupForm
            .copyWith(password: 'Secret12', passwordConfirmation: 'Secret12')
            .validate()[AccountField.password],
        AccountFieldIssue.missingSpecialCharacter,
      );
    });

    test('the confirmation must match the password', () {
      expect(
        validClientSignupForm
            .copyWith(passwordConfirmation: 'Secret@2')
            .validate(),
        {AccountField.passwordConfirmation: AccountFieldIssue.mismatch},
      );
    });
  });

  group('gender', () {
    test('copyWith sets and keeps the gender', () {
      final form = validClientSignupForm.copyWith(gender: Gender.female);

      expect(form.gender, Gender.female);
      expect(form.copyWith(name: 'Outra').gender, Gender.female);
    });

    test('copyWith can clear the gender', () {
      final form = validClientSignupForm.copyWith(gender: Gender.female);

      expect(form.copyWith(clearGender: true).gender, isNull);
    });
  });
}
