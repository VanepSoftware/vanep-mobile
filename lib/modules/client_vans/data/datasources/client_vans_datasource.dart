import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';

abstract class ClientVansDataSource {
  Future<List<ClientVan>> fetchMyVans();

  Future<ContractCredentials> fetchContractCredentials(String contractToken);
}
