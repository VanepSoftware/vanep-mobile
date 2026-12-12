import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

// The back sends the deadline of the party whose turn it is, and none outside
// AWAITING_CLIENT and AWAITING_DRIVER.
abstract class ContractSignature {
  SignatureStatus? get status;

  SignatureSendFailureCode? get sendFailureCode;

  DateTime? get sentAt;

  DateTime? get clientSignedAt;

  DateTime? get driverSignedAt;

  DateTime? get deadlineAt;

  String? get signedPdfSha256;

  ContractCancelReason? get cancelReason;

  ContractRefusalReason? get refusalReason;
}
