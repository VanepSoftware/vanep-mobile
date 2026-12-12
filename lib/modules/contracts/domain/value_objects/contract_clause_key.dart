import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

enum ContractClauseKey {
  installments('INSTALLMENTS'),
  latePayment('LATE_PAYMENT'),
  cancellation('CANCELLATION'),
  adjustment('ADJUSTMENT'),
  withdrawal('WITHDRAWAL'),
  enrollmentFee('ENROLLMENT_FEE');

  const ContractClauseKey(this.apiName);

  final String apiName;

  static ContractClauseKey? fromApi(Object? raw) =>
      findByApiName(values, (key) => key.apiName, raw);
}
