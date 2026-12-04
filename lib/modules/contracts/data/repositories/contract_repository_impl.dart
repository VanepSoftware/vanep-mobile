import 'dart:io';

import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/problem_detail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

class ContractRepositoryImpl implements ContractRepository {
  const ContractRepositoryImpl({required this.remote});

  final ContractRemoteDataSource remote;

  @override
  Future<Result<ContractFailure, Contract>> findContract(String token) {
    return guardContractCall(() => remote.findContract(token));
  }

  @override
  Future<Result<ContractFailure, ContractSummary>> findSummary(String token) {
    return guardContractCall(() => remote.findSummary(token));
  }

  @override
  Future<Result<ContractFailure, ContractPdf>> downloadDocument(
    String token, {
    required String version,
  }) {
    return guardContractCall(
      () => remote.downloadDocument(token, version: version),
    );
  }

  // TODO(VAN-32): the three signature routes are answered here only once
  // phase 2 (feat/VAN-32-m2-signature-data) adds them to the datasource.
  @override
  Future<Result<SignatureLinkFailure, SignatureLink>> findSignatureLink(
    String token,
  ) async {
    return const Err(SignatureLinkFailure.unexpected);
  }

  @override
  Future<Result<ContractRefusalFailure, Contract>> refuse(
    String token,
    ContractRefusal refusal,
  ) async {
    return const Err(ContractRefusalFailure.unexpected);
  }

  @override
  Future<Result<ContractFailure, ContractPdf>> downloadSignedDocument(
    String token, {
    required String version,
  }) async {
    return const Err(ContractFailure.unexpected);
  }

  @override
  Future<Result<ContractFailure, List<Contract>>> findContractsOfLink(
    String clientDriverToken,
  ) {
    return guardContractCall(
      () => remote.findContractsOfLink(clientDriverToken),
    );
  }
}

Future<Result<ContractFailure, T>> guardContractCall<T>(
  Future<T> Function() call,
) async {
  try {
    return Ok(await call());
  } on DioException catch (exception) {
    return Err(
      contractFailureOf(
        exception.response?.statusCode,
        code: readProblemCode(exception.response?.data),
      ),
    );
  } on FormatException {
    return const Err(ContractFailure.unexpected);
  } on FileSystemException {
    return const Err(ContractFailure.unexpected);
  }
}

const contractDocumentNotReadyCode = 'contract.document.not_ready';

ContractFailure contractFailureOf(int? status, {String code = ''}) {
  return switch (status) {
    null => ContractFailure.network,
    403 => ContractFailure.forbidden,
    404 => ContractFailure.notFound,
    409 when code == contractDocumentNotReadyCode =>
      ContractFailure.documentNotReady,
    _ => ContractFailure.unexpected,
  };
}
