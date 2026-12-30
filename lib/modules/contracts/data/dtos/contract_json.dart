import 'package:vanep_mobile/core/data/json_readers.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

export 'package:vanep_mobile/core/data/json_readers.dart';

ContractStatus? readContractStatus(Object? raw) => ContractStatus.fromApi(raw);

ContractStatus readKnownContractStatus(Object? raw) =>
    requireRead(ContractStatus.fromApi(raw), 'contract status', raw);

const signatureFieldOfListKey = {
  'signatureStatus': 'status',
  'signatureDeadlineAt': 'deadlineAt',
  'signatureCancelReason': 'cancelReason',
};

// The list sends the signature as a nested block that is null when the
// contract has no document yet.
Object? readSignatureField(Map<dynamic, dynamic> json, String key) {
  final signature = json['signature'];
  if (signature == null) return null;
  if (signature is! Map) {
    throw FormatException('Unreadable signature.', signature);
  }
  return signature[signatureFieldOfListKey[key]];
}

List<String> readTexts(Object? raw) {
  final entries = raw is List ? raw : const <Object?>[];
  return [for (final entry in entries) readText(entry)];
}

SignatureStatus? readSignatureStatus(Object? raw) =>
    SignatureStatus.fromApi(raw);

SignatureSendFailureCode? readSendFailureCode(Object? raw) =>
    SignatureSendFailureCode.fromApi(raw);

ContractCancelReason? readCancelReason(Object? raw) =>
    ContractCancelReason.fromApi(raw);

ContractRefusalReason? readRefusalReason(Object? raw) =>
    ContractRefusalReason.fromApi(raw);

// The signing page opens in the browser of the system, so only an https
// address of a host is let through.
Uri readSecureWebAddress(Object? raw) {
  final parsed = raw is String ? Uri.tryParse(raw) : null;
  final isSecure =
      parsed != null && parsed.isScheme('https') && parsed.host.isNotEmpty;
  return requireRead(isSecure ? parsed : null, 'https address', raw);
}

ContractClauseKey readClauseKey(Object? raw) =>
    requireRead(ContractClauseKey.fromApi(raw), 'clause key', raw);

// A READY document without a hash has no version to download, so it is read
// as an unknown state instead of ready.
Object? readDownloadableStatus(Map<dynamic, dynamic> json, String key) {
  final status = json[key];
  final isReady =
      ContractDocumentAvailability.fromApi(status) ==
      ContractDocumentAvailability.ready;
  return isReady && readOptionalHash(json['pdfSha256']) == null ? null : status;
}

String? readOptionalHash(Object? raw) =>
    raw is String && raw.isNotEmpty ? raw : null;

String readText(Object? raw) =>
    requireRead(raw is String ? raw : null, 'text', raw);

Object? readDriverDisplayName(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['driverName'];

List<Weekday> readWeekdays(Object? raw) {
  final entries = raw is List ? raw : const <Object?>[];
  return [for (final entry in entries) ?Weekday.fromApi(entry)];
}

List<Map<String, Object?>> readKnownClauses(Object? raw) {
  final entries = raw is List ? raw : const <Object?>[];
  return [
    for (final entry in entries)
      if (entry is Map && ContractClauseKey.fromApi(entry['key']) != null)
        Map<String, Object?>.from(entry),
  ];
}
