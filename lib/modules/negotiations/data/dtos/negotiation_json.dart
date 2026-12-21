import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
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

ProposalAdjustmentField readAdjustmentField(Object? raw) {
  return requireRead(
    ProposalAdjustmentField.fromApi(raw),
    'adjustment field',
    raw,
  );
}

double centsToAmount(int cents) => cents / 100;
