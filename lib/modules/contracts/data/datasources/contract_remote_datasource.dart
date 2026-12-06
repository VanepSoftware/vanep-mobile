import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_summary_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/signature_link_dto.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

class ContractRemoteDataSource {
  const ContractRemoteDataSource({
    required this.dio,
    required this.environment,
    required this.documentCache,
  });

  final Dio dio;

  final Environment environment;

  final ContractDocumentCache documentCache;

  Future<Contract> findContract(String token) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.contractEndpoint(token),
    );
    return ContractDto.fromJson(requireContractJson(response.data));
  }

  Future<ContractSummary> findSummary(String token) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.contractSummaryEndpoint(token),
    );
    return ContractSummaryDto.fromJson(requireContractJson(response.data));
  }

  Future<List<Contract>> findContractsOfLink(String clientDriverToken) async {
    final response = await dio.get<List<dynamic>>(
      environment.clientDriverContractsEndpoint(clientDriverToken),
    );
    return [
      for (final entry in response.data ?? const <dynamic>[])
        ContractDto.fromJson(requireContractJson(entry)),
    ];
  }

  Future<ContractPdf> downloadDocument(
    String token, {
    required String version,
  }) {
    return downloadPdfVersion(
      url: environment.contractDocumentEndpoint(token),
      token: token,
      variant: ContractDocumentVariant.original,
      version: version,
      fallbackFileName: '$token.pdf',
    );
  }

  Future<ContractPdf> downloadSignedDocument(
    String token, {
    required String version,
  }) {
    return downloadPdfVersion(
      url: environment.contractSignedDocumentEndpoint(token),
      token: token,
      variant: ContractDocumentVariant.signed,
      version: version,
      fallbackFileName: '$token-signed.pdf',
    );
  }

  Future<ContractPdf> downloadPdfVersion({
    required String url,
    required String token,
    required ContractDocumentVariant variant,
    required String version,
    required String fallbackFileName,
  }) async {
    final cached = await documentCache.find(
      token,
      version: version,
      variant: variant,
    );
    if (cached != null) return cached;
    final response = await dio.get<List<int>>(
      url,
      queryParameters: {'v': version},
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('Empty contract document.');
    }
    return documentCache.save(
      token,
      version: version,
      variant: variant,
      fileName: fileNameOfDisposition(
        response.headers.value('content-disposition'),
        fallback: fallbackFileName,
      ),
      bytes: Uint8List.fromList(bytes),
    );
  }

  // Never cached: the address of the signing page is asked for on every tap.
  Future<SignatureLink> findSignatureLink(String token) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.contractSignatureLinkEndpoint(token),
    );
    return SignatureLinkDto.fromJson(requireContractJson(response.data));
  }

  Future<Contract> refuse(String token, ContractRefusal refusal) async {
    final response = await dio.post<Map<String, dynamic>>(
      environment.contractRefuseEndpoint(token),
      data: refusalBodyOf(refusal),
    );
    return ContractDto.fromJson(requireContractJson(response.data));
  }
}

Map<String, Object?> requireContractJson(Object? payload) {
  if (payload is! Map) {
    throw FormatException('Unreadable contract payload.', payload);
  }
  return Map<String, Object?>.from(payload);
}

// The back reads the note only with OTHER, so no other reason sends one.
Map<String, Object?> refusalBodyOf(ContractRefusal refusal) {
  final trimmed = refusal.note?.trim();
  return {
    'reason': refusal.reason.apiName,
    if (refusal.reason == ContractRefusalReason.other &&
        trimmed != null &&
        trimmed.isNotEmpty)
      'note': trimmed,
  };
}

String fileNameOfDisposition(String? disposition, {required String fallback}) {
  final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition ?? '');
  final name = match?.group(1)?.trim();
  return name == null || name.isEmpty ? fallback : name;
}
