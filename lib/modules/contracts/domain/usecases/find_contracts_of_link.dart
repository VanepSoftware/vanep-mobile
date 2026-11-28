import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';

class FindContractsOfLink {
  const FindContractsOfLink(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, List<Contract>>> call(
    String clientDriverToken,
  ) {
    return repository.findContractsOfLink(clientDriverToken);
  }
}
