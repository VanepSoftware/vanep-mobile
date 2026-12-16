import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_json.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_list_item_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_summary_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/signature_link_dto.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

const contractListPageSize = 20;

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

  Future<ContractListPage> findMyContracts({
    required ContractListGroup group,
    required int page,
    String? query,
  }) async {
    final search = query?.trim() ?? '';
    final response = await dio.get<Map<String, dynamic>>(
      environment.myContractsEndpoint,
      queryParameters: {
        'group': group.apiName,
        'page': page,
        'size': contractListPageSize,
        if (search.isNotEmpty) 'q': search,
      },
    );
    return readContractListPage(response.data);
  }

  Future<ContractListCounts> countMyContracts() async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.myContractCountsEndpoint,
    );
    final json = requireContractJson(response.data);
    return ContractListCounts(
      pending: readInt(json['pending']),
      active: readInt(json['active']),
      closed: readInt(json['closed']),
    );
  }
}

// A contract status the app does not know yet is left out of the page, as
// the rest of the module does with values outside its enums.
ContractListPage readContractListPage(Object? payload) {
  final body = requireContractJson(payload);
  final isLast = body['last'];
  if (isLast is! bool) throw FormatException('Unreadable page end.', body);
  final content = body['content'];
  if (content is! List) throw FormatException('Unreadable page.', body);
  return ContractListPage(
    items: [
      for (final entry in content)
        if (entry is Map && ContractStatus.fromApi(entry['status']) != null)
          ContractListItemDto.fromJson(requireContractJson(entry)),
    ],
    isLast: isLast,
    totalElements: readInt(body['totalElements']),
  );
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
