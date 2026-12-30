import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

abstract class ContractRepository {
  Future<Result<ContractFailure, Contract>> findContract(String token);

  Future<Result<ContractFailure, ContractSummary>> findSummary(String token);

  Future<Result<ContractFailure, ContractPdf>> downloadDocument(
    String token, {
    required String version,
  });

  Future<Result<ContractFailure, List<Contract>>> findContractsOfLink(
    String clientDriverToken,
  );

  // Never cached: the turn may have changed since the last request.
  Future<Result<SignatureLinkFailure, SignatureLink>> findSignatureLink(
    String token,
  );

  Future<Result<ContractRefusalFailure, Contract>> refuse(
    String token,
    ContractRefusal refusal,
  );

  Future<Result<ContractFailure, ContractPdf>> downloadSignedDocument(
    String token, {
    required String version,
  });

  Future<Result<ContractFailure, ContractListPage>> findMyContracts({
    required ContractListGroup group,
    required int page,
    String? query,
  });

  Future<Result<ContractFailure, ContractListCounts>> countMyContracts();
}
