import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/domain/repositories/client_vans_repository.dart';

class FindContractCredentials {
  const FindContractCredentials(this.repository);

  final ClientVansRepository repository;

  Future<Result<ClientVansFailure, ContractCredentials>> call(
    String contractToken,
  ) {
    return repository.findContractCredentials(contractToken);
  }
}
