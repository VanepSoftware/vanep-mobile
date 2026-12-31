import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/google_signup_ticket.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

const validCpf = '529.982.247-25';

final validClientSignupForm = SignupForm(
  type: UserType.client,
  name: 'Ana Cliente',
  email: 'ana@vanep.com.br',
  password: 'Secret@1',
  passwordConfirmation: 'Secret@1',
  document: validCpf,
  phone: '(11) 99999-0000',
  birthDate: DateTime(1990, 5, 15),
  gender: Gender.female,
  acceptTerms: true,
);

final signupNow = DateTime(2026, 12, 31, 10);

final sentSignupCode = SignupCode(
  email: 'ana@vanep.com.br',
  expiresAt: signupNow.add(const Duration(minutes: 30)),
  resendAt: signupNow.add(const Duration(minutes: 1)),
  wasSentNow: true,
);

final signupDraft = SignupDraft(
  form: validClientSignupForm,
  code: sentSignupCode,
);

final validDriverSignupForm = validClientSignupForm.copyWith(
  type: UserType.driver,
  displayName: ' Trans Vans ',
  cnpj: '11.222.333/0001-81',
  experienceYears: '7',
);

const googleTicket = GoogleSignupTicket(
  ticket: 'ticket-1',
  email: 'novo@gmail.com',
  name: 'Novo Usuário',
);
