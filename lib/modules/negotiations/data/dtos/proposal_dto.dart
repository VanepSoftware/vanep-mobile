import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/modules/negotiations/data/dtos/negotiation_json.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/pending_credential_dto.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/core/data/postal_address_dto.dart';
import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';

part 'proposal_dto.freezed.dart';
part 'proposal_dto.g.dart';

@Freezed(toJson: false)
abstract class ProposalItemDto with _$ProposalItemDto implements ProposalItem {
  const factory ProposalItemDto({
    @JsonKey(fromJson: readToken) required String dependentToken,
    String? dependentName,
    @Default('') String dependentFirstName,
    int? dependentAge,
    String? schoolName,
    PostalAddressDto? schoolAddress,
    String? pickupNeighborhood,
    String? pickupCityName,
    String? pickupStateUf,
    PostalAddressDto? pickupAddress,
    @Default([]) List<ScheduleSlotDto> slots,
  }) = _ProposalItemDto;

  factory ProposalItemDto.fromJson(Map<String, Object?> json) =>
      _$ProposalItemDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ProposalVehicleDto
    with _$ProposalVehicleDto
    implements ProposalVehicle {
  const factory ProposalVehicleDto({
    String? token,
    @Default('') String plate,
    @Default('') String brand,
    @Default('') String model,
    @Default(0) int manufactureYear,
    @Default('') String color,
    @Default(0) int capacity,
  }) = _ProposalVehicleDto;

  factory ProposalVehicleDto.fromJson(Map<String, Object?> json) =>
      _$ProposalVehicleDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ProposalAdjustmentDto
    with _$ProposalAdjustmentDto
    implements ProposalAdjustment {
  const factory ProposalAdjustmentDto({
    @JsonKey(fromJson: readAdjustmentField)
    required ProposalAdjustmentField field,
    String? suggestedValue,
    String? note,
    @JsonKey(fromJson: readInstant) required DateTime createdAt,
    @JsonKey(fromJson: readOptionalInstant) DateTime? answeredAt,
  }) = _ProposalAdjustmentDto;

  factory ProposalAdjustmentDto.fromJson(Map<String, Object?> json) =>
      _$ProposalAdjustmentDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ProposalDto with _$ProposalDto implements Proposal {
  const factory ProposalDto({
    @JsonKey(fromJson: readToken) required String token,
    @JsonKey(fromJson: readToken) required String serviceRequestToken,
    @JsonKey(fromJson: readToken) required String clientDriverToken,
    @JsonKey(fromJson: readInt) required int version,
    @JsonKey(fromJson: readProposalStatus) required ProposalStatus status,
    @JsonKey(fromJson: readInstant) required DateTime validUntil,
    @JsonKey(fromJson: readCalendarDate) required DateTime startsOn,
    @JsonKey(fromJson: readCalendarDate) required DateTime endsOn,
    @JsonKey(name: 'totalAmount', fromJson: readCents)
    required int totalAmountCents,
    @JsonKey(fromJson: readInt) required int installments,
    @JsonKey(name: 'installmentAmount', fromJson: readCents)
    required int installmentAmountCents,
    @JsonKey(name: 'lastInstallmentAmount', fromJson: readCents)
    required int lastInstallmentAmountCents,
    @JsonKey(fromJson: readInt) required int dueDay,
    @JsonKey(name: 'enrollmentFee', fromJson: readOptionalCents)
    int? enrollmentFeeCents,
    @JsonKey(fromJson: readAdjustmentPolicy)
    required ProposalAdjustmentPolicy adjustmentPolicy,
    @JsonKey(fromJson: readCancellationPolicy)
    required ProposalCancellationPolicy cancellationPolicy,
    ProposalVehicleDto? vehicle,
    String? message,
    @JsonKey(fromJson: ProposalDeclineReason.fromApi)
    ProposalDeclineReason? declineReason,
    String? declineNote,
    @JsonKey(fromJson: readOptionalInstant) DateTime? acceptedAt,
    String? contractToken,
    @Default(false) bool awaitingCredentials,
    @JsonKey(fromJson: readPendingCredentials)
    List<PendingCredentialDto>? pendingCredentials,
    @Default([]) List<ProposalItemDto> items,
    @Default([]) List<ProposalAdjustmentDto> adjustments,
    int? driverWaitToleranceMinutes,
    @JsonKey(fromJson: readInstant) required DateTime createdAt,
    @JsonKey(fromJson: readInstant) required DateTime updatedAt,
  }) = _ProposalDto;

  factory ProposalDto.fromJson(Map<String, Object?> json) =>
      _$ProposalDtoFromJson(json);
}
