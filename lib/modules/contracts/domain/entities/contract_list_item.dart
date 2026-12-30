import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

abstract class ContractListItem {
  String get token;

  ContractStatus get status;

  String get clientName;

  String get driverName;

  List<String> get dependentNames;

  DateTime get startsOn;

  DateTime get endsOn;

  SignatureStatus? get signatureStatus;

  DateTime? get signatureDeadlineAt;

  ContractCancelReason? get cancelReason;

  DateTime? get closedAt;
}
