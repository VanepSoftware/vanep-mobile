import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

class DownloadSignedContractDocument {
  const DownloadSignedContractDocument(this.repository);

  final ContractRepository repository;

  Future<Result<ContractFailure, ContractPdf>> call(
    String token, {
    required String version,
  }) {
    return repository.downloadSignedDocument(token, version: version);
  }
}
