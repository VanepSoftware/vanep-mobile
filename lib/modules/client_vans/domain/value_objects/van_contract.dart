import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

const vanContractStatusPriority = [
  ContractStatus.active,
  ContractStatus.signed,
  ContractStatus.awaitingSignatures,
  ContractStatus.suspended,
];

Contract? selectVanContract(List<Contract> contracts) {
  if (contracts.isEmpty) return null;
  for (final status in vanContractStatusPriority) {
    for (final contract in contracts) {
      if (contract.status == status) return contract;
    }
  }
  return contracts.first;
}

bool isContractInProgress(Contract contract) =>
    vanContractStatusPriority.contains(contract.status);
