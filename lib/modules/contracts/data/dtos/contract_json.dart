import 'package:vanep_mobile/core/data/json_readers.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

export 'package:vanep_mobile/core/data/json_readers.dart';

ContractStatus? readContractStatus(Object? raw) => ContractStatus.fromApi(raw);

ContractClauseKey readClauseKey(Object? raw) =>
    requireRead(ContractClauseKey.fromApi(raw), 'clause key', raw);

String readText(Object? raw) =>
    requireRead(raw is String ? raw : null, 'text', raw);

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
