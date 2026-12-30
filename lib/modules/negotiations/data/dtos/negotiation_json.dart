import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';
import 'package:vanep_mobile/core/data/json_readers.dart';

export 'package:vanep_mobile/core/data/json_readers.dart';

ServiceRequestStatus readServiceRequestStatus(Object? raw) {
  return requireRead(ServiceRequestStatus.fromApi(raw), 'request status', raw);
}

ServiceRequestWithdrawalReason? readWithdrawalReason(Object? raw) =>
    ServiceRequestWithdrawalReason.fromApi(raw);

ProposalStatus readProposalStatus(Object? raw) {
  return requireRead(ProposalStatus.fromApi(raw), 'proposal status', raw);
}

ProposalAdjustmentPolicy readAdjustmentPolicy(Object? raw) {
  return requireRead(
    ProposalAdjustmentPolicy.fromApi(raw),
    'adjustment policy',
    raw,
  );
}

ProposalCancellationPolicy readCancellationPolicy(Object? raw) {
  return requireRead(
    ProposalCancellationPolicy.fromApi(raw),
    'cancellation policy',
    raw,
  );
}

Map<String, Object?> requireJsonObject(Object? payload) {
  if (payload is! Map<String, dynamic>) {
    throw FormatException('Unreadable negotiation payload.', payload);
  }
  return Map<String, Object?>.from(payload);
}

List<T> readEachJsonObject<T>(
  Object? payload,
  T Function(Map<String, Object?> json) read,
) {
  if (payload is! List) {
    throw FormatException('Unreadable negotiation list.', payload);
  }
  return [for (final entry in payload) read(requireJsonObject(entry))];
}

double centsToAmount(int cents) => cents / 100;
