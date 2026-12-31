import 'package:equatable/equatable.dart';

/// The code that confirms the e-mail of a sign-up still without an account.
class SignupCode extends Equatable {
  const SignupCode({
    required this.email,
    required this.expiresAt,
    required this.resendAt,
    this.isLimited = false,
    this.wasSentNow = false,
  });

  final String email;
  final DateTime expiresAt;

  /// When another code can be asked for.
  final DateTime resendAt;

  /// The daily limit was reached, so [resendAt] may be hours away.
  final bool isLimited;

  /// False when the API kept the code it had sent before.
  final bool wasSentNow;

  bool isFor(String otherEmail) =>
      email.trim().toLowerCase() == otherEmail.trim().toLowerCase();

  bool isUsableFor(String otherEmail, DateTime now) =>
      isFor(otherEmail) && now.isBefore(expiresAt);

  @override
  List<Object?> get props => [
    email,
    expiresAt,
    resendAt,
    isLimited,
    wasSentNow,
  ];
}
