import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/data/postal_address_dto.dart';
import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_json.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

part 'contract_dto.freezed.dart';
part 'contract_dto.g.dart';

@Freezed(toJson: false)
abstract class ContractItemDto with _$ContractItemDto implements ContractItem {
  const factory ContractItemDto({
    @JsonKey(fromJson: readToken) required String token,
    @JsonKey(fromJson: readToken) required String dependentToken,
    @JsonKey(fromJson: readText) required String dependentName,
    int? dependentAge,
    @JsonKey(fromJson: readText) required String schoolName,
    PostalAddressDto? schoolAddress,
    @JsonKey(fromJson: readText) required String pickupStreet,
    String? pickupNumber,
    String? pickupComplement,
    String? pickupNeighborhood,
    @JsonKey(fromJson: readText) required String pickupCityName,
    String? pickupStateUf,
    String? pickupZipCode,
    @Default([]) List<ScheduleSlotDto> slots,
  }) = _ContractItemDto;

  factory ContractItemDto.fromJson(Map<String, Object?> json) =>
      _$ContractItemDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractVehicleDto
    with _$ContractVehicleDto
    implements ContractVehicle {
  const factory ContractVehicleDto({
    @JsonKey(fromJson: readText) required String plate,
    @JsonKey(fromJson: readText) required String brand,
    @JsonKey(fromJson: readText) required String model,
    int? manufactureYear,
    @JsonKey(fromJson: readText) required String color,
    @JsonKey(name: 'photoFront') String? photoFrontUrl,
    @JsonKey(name: 'photoSide') String? photoSideUrl,
  }) = _ContractVehicleDto;

  factory ContractVehicleDto.fromJson(Map<String, Object?> json) =>
      _$ContractVehicleDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractDocumentInfoDto
    with _$ContractDocumentInfoDto
    implements ContractDocumentInfo {
  const factory ContractDocumentInfoDto({
    @JsonKey(
      name: 'status',
      readValue: readDownloadableStatus,
      fromJson: ContractDocumentAvailability.fromApi,
    )
    required ContractDocumentAvailability availability,
    @JsonKey(fromJson: readInt) required int templateVersion,
    @JsonKey(fromJson: readOptionalHash) String? pdfSha256,
    @JsonKey(fromJson: readInstant) required DateTime generatedAt,
  }) = _ContractDocumentInfoDto;

  factory ContractDocumentInfoDto.fromJson(Map<String, Object?> json) =>
      _$ContractDocumentInfoDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractSignatureDto
    with _$ContractSignatureDto
    implements ContractSignature {
  const factory ContractSignatureDto({
    @JsonKey(fromJson: readSignatureStatus) SignatureStatus? status,
    @JsonKey(fromJson: readSendFailureCode)
    SignatureSendFailureCode? sendFailureCode,
    @JsonKey(fromJson: readOptionalInstant) DateTime? sentAt,
    @JsonKey(fromJson: readOptionalInstant) DateTime? clientSignedAt,
    @JsonKey(fromJson: readOptionalInstant) DateTime? driverSignedAt,
    @JsonKey(fromJson: readOptionalInstant) DateTime? deadlineAt,
    @JsonKey(fromJson: readOptionalHash) String? signedPdfSha256,
    @JsonKey(fromJson: readCancelReason) ContractCancelReason? cancelReason,
    @JsonKey(fromJson: readRefusalReason) ContractRefusalReason? refusalReason,
  }) = _ContractSignatureDto;

  factory ContractSignatureDto.fromJson(Map<String, Object?> json) =>
      _$ContractSignatureDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractDto with _$ContractDto implements Contract {
  const factory ContractDto({
    @JsonKey(fromJson: readToken) required String token,
    @JsonKey(fromJson: readContractStatus) ContractStatus? status,
    @JsonKey(fromJson: readToken) required String clientToken,
    @JsonKey(fromJson: readText) required String clientName,
    String? clientPhone,
    @JsonKey(fromJson: readText) required String driverName,
    @JsonKey(readValue: readDriverDisplayName, fromJson: readText)
    required String driverDisplayName,
    @JsonKey(fromJson: readToken) required String driverToken,
    String? vehicleToken,
    ContractVehicleDto? vehicle,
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
    @Default([]) List<ContractItemDto> items,
    int? driverWaitToleranceMinutes,
    ContractDocumentInfoDto? document,
    ContractSignatureDto? signature,
    @JsonKey(fromJson: readOptionalInstant) DateTime? closedAt,
    @JsonKey(fromJson: readInstant) required DateTime createdAt,
  }) = _ContractDto;

  factory ContractDto.fromJson(Map<String, Object?> json) =>
      _$ContractDtoFromJson(json);
}
