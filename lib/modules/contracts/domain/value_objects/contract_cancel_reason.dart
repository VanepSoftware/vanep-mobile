import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

enum ContractCancelReason {
  clientRefused('CLIENT_REFUSED'),
  driverRefused('DRIVER_REFUSED'),
  signatureExpired('SIGNATURE_EXPIRED'),
  slotTaken('SLOT_TAKEN'),
  contractedElsewhere('CONTRACTED_ELSEWHERE'),
  adminCancelled('ADMIN_CANCELLED');

  const ContractCancelReason(this.apiName);

  final String apiName;

  static ContractCancelReason? fromApi(Object? raw) =>
      findByApiName(values, (reason) => reason.apiName, raw);
}
