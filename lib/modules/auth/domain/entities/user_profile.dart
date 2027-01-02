import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/onboarding_step.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

abstract class UserProfile {
  String get token;

  String? get name;

  String? get email;

  String? get phone;

  String? get document;

  String? get birthDate;

  Gender? get gender;

  UserType? get type;

  String? get pendingEmail;

  DateTime? get nameChangeAvailableAt;

  DateTime? get phoneChangeAvailableAt;

  DateTime? get emailChangeAvailableAt;

  List<OnboardingStep> get pendingOnboardingSteps;

  /// False for an account that only signs in with Google.
  bool get hasPassword;
}
