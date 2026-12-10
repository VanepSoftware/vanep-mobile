import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';

enum GuardianStatus {
  invited,
  awaitingApproval,
  active;

  static GuardianStatus fromApi(String? value) => switch (value) {
    'AWAITING_APPROVAL' => GuardianStatus.awaitingApproval,
    'ACTIVE' => GuardianStatus.active,
    _ => GuardianStatus.invited,
  };
}

/// What the owner lets the secondary guardian do; reading the child is implicit.
class GuardianPermissions extends Equatable {
  const GuardianPermissions({
    this.canEditSchoolDays = false,
    this.canEditDetails = false,
    this.canViewContract = false,
  });

  final bool canEditSchoolDays;
  final bool canEditDetails;
  final bool canViewContract;

  GuardianPermissions copyWith({
    bool? canEditSchoolDays,
    bool? canEditDetails,
    bool? canViewContract,
  }) => GuardianPermissions(
    canEditSchoolDays: canEditSchoolDays ?? this.canEditSchoolDays,
    canEditDetails: canEditDetails ?? this.canEditDetails,
    canViewContract: canViewContract ?? this.canViewContract,
  );

  @override
  List<Object?> get props => [
    canEditSchoolDays,
    canEditDetails,
    canViewContract,
  ];
}

/// The owner's view of the one secondary guardian of a dependent.
class DependentGuardian extends Equatable {
  const DependentGuardian({
    required this.status,
    required this.expiresAt,
    required this.permissions,
    this.code,
    this.guardianName,
  });

  final GuardianStatus status;
  final DateTime expiresAt;
  final GuardianPermissions permissions;

  /// Only while nobody used the invite.
  final String? code;
  final String? guardianName;

  bool isExpiredAt(DateTime now) =>
      status == GuardianStatus.invited && !expiresAt.isAfter(now);

  @override
  List<Object?> get props => [
    status,
    expiresAt,
    permissions,
    code,
    guardianName,
  ];
}

/// What a guardian code reveals before the other parent accepts it.
class GuardianInvitePreview extends Equatable {
  const GuardianInvitePreview({
    required this.dependentName,
    required this.ownerFirstName,
    required this.expiresAt,
    required this.possibleDuplicate,
  });

  final String dependentName;
  final String ownerFirstName;
  final DateTime expiresAt;

  /// The caller already has a child with the same name and birth date.
  final bool possibleDuplicate;

  @override
  List<Object?> get props => [
    dependentName,
    ownerFirstName,
    expiresAt,
    possibleDuplicate,
  ];
}

/// A child another parent shares with the caller, and what the caller may do.
class SharedDependent extends Equatable {
  const SharedDependent({
    required this.dependent,
    required this.ownerName,
    required this.permissions,
  });

  final Dependent dependent;
  final String ownerName;
  final GuardianPermissions permissions;

  SharedDependent withDependent(Dependent updated) => SharedDependent(
    dependent: updated,
    ownerName: ownerName,
    permissions: permissions,
  );

  @override
  List<Object?> get props => [dependent.token, ownerName, permissions];
}

/// The contract in force for one child; amounts stay with the owner.
class GuardianContract extends Equatable {
  const GuardianContract({
    required this.driverName,
    required this.startsOn,
    required this.endsOn,
    required this.schoolName,
    required this.pickup,
  });

  final String driverName;
  final DateTime startsOn;
  final DateTime endsOn;
  final String schoolName;
  final String pickup;

  @override
  List<Object?> get props => [driverName, startsOn, endsOn, schoolName, pickup];
}
