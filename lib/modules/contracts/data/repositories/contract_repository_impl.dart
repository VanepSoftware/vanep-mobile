import 'dart:io';

import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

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

  @override
  Future<Result<SignatureLinkFailure, SignatureLink>> findSignatureLink(
    String token,
  ) {
    return guardRemoteCall(
      () => remote.findSignatureLink(token),
      failureOf: signatureLinkFailureOf,
      unreadable: SignatureLinkFailure.unexpected,
    );
  }

  @override
  Future<Result<ContractRefusalFailure, Contract>> refuse(
    String token,
    ContractRefusal refusal,
  ) {
    return guardRemoteCall(
      () => remote.refuse(token, refusal),
      failureOf: contractRefusalFailureOf,
      unreadable: ContractRefusalFailure.unexpected,
    );
  }

  @override
  Future<Result<ContractFailure, ContractPdf>> downloadSignedDocument(
    String token, {
    required String version,
  }) {
    return guardRemoteCall(
      () => remote.downloadSignedDocument(token, version: version),
      failureOf: signedDocumentFailureOf,
      unreadable: ContractFailure.unexpected,
    );
  }

  @override
  Future<Result<ContractFailure, List<Contract>>> findContractsOfLink(
    String clientDriverToken,
  ) {
    return guardContractCall(
      () => remote.findContractsOfLink(clientDriverToken),
    );
  }

  // TODO(VAN-63): stub so phase 1 compiles alone; phase 2 reads
  // GET /api/contracts/me through the datasource.
  @override
  Future<Result<ContractFailure, ContractListPage>> findMyContracts({
    required ContractListGroup group,
    required int page,
    String? query,
  }) async => const Err(ContractFailure.unexpected);

  // TODO(VAN-63): stub so phase 1 compiles alone; phase 2 reads
  // GET /api/contracts/me/counts through the datasource.
  @override
  Future<Result<ContractFailure, ContractListCounts>>
  countMyContracts() async => const Err(ContractFailure.unexpected);
}

Future<Result<ContractFailure, T>> guardContractCall<T>(
  Future<T> Function() call,
) {
  return guardRemoteCall(
    call,
    failureOf: (problem) =>
        contractFailureOf(problem.status, code: problem.code ?? ''),
    unreadable: ContractFailure.unexpected,
  );
}

Future<Result<F, T>> guardRemoteCall<F, T>(
  Future<T> Function() call, {
  required F Function(ApiProblem problem) failureOf,
  required F unreadable,
}) async {
  try {
    return Ok(await call());
  } on DioException catch (exception) {
    return Err(failureOf(ApiProblem.fromDioException(exception)));
  } on FormatException {
    return Err(unreadable);
  } on FileSystemException {
    return Err(unreadable);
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

const signedDocumentNotReadyCode = 'contract.signature.not_signed';

ContractFailure signedDocumentFailureOf(ApiProblem problem) {
  return problem.status == 409 && problem.hasCode(signedDocumentNotReadyCode)
      ? ContractFailure.signedDocumentNotReady
      : contractFailureOf(problem.status, code: problem.code ?? '');
}

const signatureDisabledCode = 'contract.signature.disabled';

const signatureNotAwaitingCode = 'contract.signature.not_awaiting';

const signatureLinkFailureByCode = {
  'contract.signature.not_sent': SignatureLinkFailure.notSent,
  'contract.signature.send_failed': SignatureLinkFailure.sendFailed,
  signatureDisabledCode: SignatureLinkFailure.disabled,
  'contract.signature.not_your_turn': SignatureLinkFailure.notYourTurn,
  'contract.signature.already_signed': SignatureLinkFailure.alreadySigned,
  signatureNotAwaitingCode: SignatureLinkFailure.notAwaiting,
};

SignatureLinkFailure signatureLinkFailureOf(ApiProblem problem) {
  return switch (problem.status) {
    null => SignatureLinkFailure.network,
    403 => SignatureLinkFailure.forbidden,
    404 => SignatureLinkFailure.notFound,
    409 =>
      signatureLinkFailureByCode[problem.code] ??
          SignatureLinkFailure.unexpected,
    _ => SignatureLinkFailure.unexpected,
  };
}

const contractRefusalFailureByCode = {
  'contract.refusal.already_signed': ContractRefusalFailure.alreadySigned,
  signatureNotAwaitingCode: ContractRefusalFailure.notAwaiting,
  signatureDisabledCode: ContractRefusalFailure.disabled,
};

const noteFieldName = 'note';

ContractRefusalFailure contractRefusalFailureOf(ApiProblem problem) {
  final isNoteInvalid =
      problem.field == noteFieldName ||
      problem.errors.any((error) => error.field == noteFieldName);
  return switch (problem.status) {
    null => ContractRefusalFailure.network,
    403 => ContractRefusalFailure.forbidden,
    404 => ContractRefusalFailure.notFound,
    503 when problem.hasCode('contract.signature.provider_unavailable') =>
      ContractRefusalFailure.providerUnavailable,
    409 =>
      contractRefusalFailureByCode[problem.code] ??
          ContractRefusalFailure.unexpected,
    422 when problem.hasCode('contract.refusal.note_required') =>
      ContractRefusalFailure.noteRequired,
    422 when problem.hasCode('contract.refusal.reason_not_allowed') =>
      ContractRefusalFailure.reasonNotAllowed,
    400 when isNoteInvalid => ContractRefusalFailure.noteTooLong,
    _ => ContractRefusalFailure.unexpected,
  };
}
