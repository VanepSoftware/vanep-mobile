import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';

class ListMyContracts {
  const ListMyContracts(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, ContractListPage>> call({
    required ContractListGroup group,
    required int page,
    String? query,
  }) {
    return repository.findMyContracts(group: group, page: page, query: query);
  }
}
