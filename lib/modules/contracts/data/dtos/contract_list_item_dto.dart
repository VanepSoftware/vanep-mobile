import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/modules/contracts/data/dtos/contract_json.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

part 'contract_list_item_dto.freezed.dart';
part 'contract_list_item_dto.g.dart';

@Freezed(toJson: false)
abstract class ContractListItemDto
    with _$ContractListItemDto
    implements ContractListItem {
  const factory ContractListItemDto({
    @JsonKey(fromJson: readToken) required String token,
    @JsonKey(fromJson: readKnownContractStatus) required ContractStatus status,
    @JsonKey(fromJson: readText) required String clientName,
    @JsonKey(fromJson: readText) required String driverName,
    @JsonKey(fromJson: readTexts) @Default([]) List<String> dependentNames,
    @JsonKey(fromJson: readCalendarDate) required DateTime startsOn,
    @JsonKey(fromJson: readCalendarDate) required DateTime endsOn,
    @JsonKey(
      name: 'signatureStatus',
      readValue: readSignatureField,
      fromJson: readSignatureStatus,
    )
    SignatureStatus? signatureStatus,
    @JsonKey(
      name: 'signatureDeadlineAt',
      readValue: readSignatureField,
      fromJson: readOptionalInstant,
    )
    DateTime? signatureDeadlineAt,
    @JsonKey(
      name: 'signatureCancelReason',
      readValue: readSignatureField,
      fromJson: readCancelReason,
    )
    ContractCancelReason? cancelReason,
    @JsonKey(fromJson: readOptionalInstant) DateTime? closedAt,
  }) = _ContractListItemDto;

  factory ContractListItemDto.fromJson(Map<String, Object?> json) =>
      _$ContractListItemDtoFromJson(json);
}
