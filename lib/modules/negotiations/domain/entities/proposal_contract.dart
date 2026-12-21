import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

abstract class ProposalContract {
  String get token;

  ContractStatus get status;

  ContractCancelReason? get cancelReason;
}
