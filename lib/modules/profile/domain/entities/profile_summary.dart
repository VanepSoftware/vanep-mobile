import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/profile/domain/value_objects/assistant_status.dart';
import 'package:vanep_mobile/modules/profile/domain/value_objects/driver_approval_status.dart';
import 'package:vanep_mobile/modules/profile/domain/entities/pending_invite.dart';

sealed class ProfileSummary {
  String get token;

  String? get photoUrl;

  UserProfile? get user;
}

abstract class ClientProfileSummary extends ProfileSummary {
  double? get rating;

  bool? get active;
}

abstract class DriverProfileSummary extends ProfileSummary {
  String? get displayName;

  double? get rating;

  int? get ratingCount;

  int? get experienceYears;

  String? get city;

  DriverApprovalStatus? get approvalStatus;

  bool? get available;

  bool? get active;
}

abstract class AssistantProfileSummary extends ProfileSummary {
  AssistantStatus? get status;

  PendingInvite? get pendingInvite;
}
