import 'package:equatable/equatable.dart';

class SignatureLink extends Equatable {
  const SignatureLink({required this.url, this.deadlineAt});

  final Uri url;

  final DateTime? deadlineAt;

  @override
  List<Object?> get props => [url, deadlineAt];
}
