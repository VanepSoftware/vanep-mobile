import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/pending_credential.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';

export 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';

abstract class Proposal {
  String get token;

  String get serviceRequestToken;

  String get clientDriverToken;

  int get version;

  ProposalStatus get status;

  DateTime get validUntil;

  DateTime get startsOn;

  DateTime get endsOn;

  int get totalAmountCents;

  int get installments;

  int get installmentAmountCents;

  int get lastInstallmentAmountCents;

  int get dueDay;

  int? get enrollmentFeeCents;

  ProposalAdjustmentPolicy get adjustmentPolicy;

  ProposalCancellationPolicy get cancellationPolicy;

  ProposalVehicle? get vehicle;

  String? get message;

  ProposalDeclineReason? get declineReason;

  String? get declineNote;

  DateTime? get acceptedAt;

  String? get contractToken;

  bool get awaitingCredentials;

  List<PendingCredential>? get pendingCredentials;

  List<ProposalItem> get items;

  List<ProposalAdjustment> get adjustments;

  int? get driverWaitToleranceMinutes;

  DateTime get createdAt;

  DateTime get updatedAt;
}

abstract class ProposalItem {
  String get dependentToken;

  String? get dependentName;

  String get dependentFirstName;

  // Only the driver receives the age.
  int? get dependentAge;

  String? get schoolName;

  PostalAddress? get schoolAddress;

  String? get pickupNeighborhood;

  String? get pickupCityName;

  String? get pickupStateUf;

  // Only the client receives the full pickup address.
  PostalAddress? get pickupAddress;

  List<ScheduleSlot> get slots;
}

abstract class ProposalVehicle {
  String? get token;

  String get plate;

  String get brand;

  String get model;

  int get manufactureYear;

  String get color;

  int get capacity;
}

abstract class ProposalAdjustment {
  ProposalAdjustmentField get field;

  String? get suggestedValue;

  String? get note;

  DateTime get createdAt;

  /// When the driver kept the version as it is.
  DateTime? get answeredAt;
}
