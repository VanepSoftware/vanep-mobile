import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

class FindSignatureLink {
  const FindSignatureLink(this.repository);

  final ContractRepository repository;

  Future<Result<SignatureLinkFailure, SignatureLink>> call(String token) {
    return repository.findSignatureLink(token);
  }
}
