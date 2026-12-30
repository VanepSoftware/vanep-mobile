import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';

// The back's limit for the note of "Other" (ContractRefusalRequestDTO).
const contractRefusalNoteMaxLength = 280;

class ContractRefusal extends Equatable {
  const ContractRefusal(this.reason, {this.note});

  final ContractRefusalReason reason;

  final String? note;

  @override
  List<Object?> get props => [reason, note];
}

// Only "Other" carries the note: the back ignores it with any other reason.
Result<ContractRefusalFailure, ContractRefusal> buildContractRefusal(
  ContractRefusalReason reason, {
  String? note,
}) {
  if (reason != ContractRefusalReason.other) {
    return Ok(ContractRefusal(reason));
  }
  final trimmed = note?.trim() ?? '';
  if (trimmed.isEmpty) return const Err(ContractRefusalFailure.noteRequired);
  if (trimmed.length > contractRefusalNoteMaxLength) {
    return const Err(ContractRefusalFailure.noteTooLong);
  }
  return Ok(ContractRefusal(reason, note: trimmed));
}
