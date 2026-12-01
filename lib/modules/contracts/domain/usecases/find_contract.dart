import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';

class FindContract {
  const FindContract(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, Contract>> call(String token) {
    return repository.findContract(token);
  }
}
