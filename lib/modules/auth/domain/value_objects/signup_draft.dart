import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';

/// A sign-up that waits for its code. It never carries the password.
class SignupDraft extends Equatable {
  SignupDraft({required SignupForm form, required this.code})
    : form = form.copyWith(password: '', passwordConfirmation: '');

  final SignupForm form;
  final SignupCode code;

  @override
  List<Object?> get props => [form, code];
}
