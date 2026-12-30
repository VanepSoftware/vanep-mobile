import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';

class RefuseContract {
  const RefuseContract(this.repository);

  final ContractRepository repository;

  Future<Result<ContractRefusalFailure, Contract>> call(
    String token,
    ContractRefusal refusal,
  ) {
    return repository.refuse(token, refusal);
  }
}
