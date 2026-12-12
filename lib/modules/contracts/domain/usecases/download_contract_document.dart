import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';

class DownloadContractDocument {
  const DownloadContractDocument(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, ContractPdf>> call(
    String token, {
    required String version,
  }) {
    return repository.downloadDocument(token, version: version);
  }
}
