import 'package:equatable/equatable.dart';

/// What an invite code reveals before the family accepts it.
class FamilyInvitePreview extends Equatable {
  const FamilyInvitePreview({
    required this.driverFirstName,
    this.schoolName,
    this.studentFirstName,
  });

  final String driverFirstName;
  final String? schoolName;
  final String? studentFirstName;

  @override
  List<Object?> get props => [driverFirstName, schoolName, studentFirstName];
}
