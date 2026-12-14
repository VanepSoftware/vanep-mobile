import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';

class CountMyContracts {
  const CountMyContracts(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, ContractListCounts>> call() {
    return repository.countMyContracts();
  }
}
