import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/data/json_readers.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_contract.dart';

part 'proposal_contract_dto.freezed.dart';
part 'proposal_contract_dto.g.dart';

@Freezed(toJson: false)
abstract class ProposalContractDto
    with _$ProposalContractDto
    implements ProposalContract {
  const factory ProposalContractDto({
    @JsonKey(fromJson: readToken) required String token,
    @JsonKey(fromJson: readKnownContractStatus) required ContractStatus status,
    @JsonKey(fromJson: ContractCancelReason.fromApi)
    ContractCancelReason? cancelReason,
  }) = _ProposalContractDto;

  factory ProposalContractDto.fromJson(Map<String, Object?> json) =>
      _$ProposalContractDtoFromJson(json);
}

ContractStatus readKnownContractStatus(Object? raw) {
  return requireRead(ContractStatus.fromApi(raw), 'contract status', raw);
}

// A contract status this build does not know reads as no contract, so one
// new status on the back does not break the whole list.
ProposalContractDto? readProposalContract(Object? raw) {
  if (raw is! Map<String, Object?> ||
      ContractStatus.fromApi(raw['status']) == null) {
    return null;
  }
  return ProposalContractDto.fromJson(raw);
}
