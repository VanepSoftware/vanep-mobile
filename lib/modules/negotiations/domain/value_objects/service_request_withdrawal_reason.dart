import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

// Why the API withdrew a request on its own. A request the family cancelled
// carries no reason.
enum ServiceRequestWithdrawalReason {
  contractedElsewhere('CONTRACTED_ELSEWHERE');

  const ServiceRequestWithdrawalReason(this.apiName);

  final String apiName;

  static ServiceRequestWithdrawalReason? fromApi(Object? raw) =>
      findByApiName(values, (reason) => reason.apiName, raw);
}
