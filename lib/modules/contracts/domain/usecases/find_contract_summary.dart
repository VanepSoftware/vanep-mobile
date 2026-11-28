import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';

class FindContractSummary {
  const FindContractSummary(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, ContractSummary>> call(String token) {
    return repository.findSummary(token);
  }
}
