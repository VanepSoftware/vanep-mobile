import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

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
}
