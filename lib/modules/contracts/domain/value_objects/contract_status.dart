import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

enum ContractStatus {
  awaitingSignatures('AWAITING_SIGNATURES'),
  signed('SIGNED'),
  active('ACTIVE'),
  suspended('SUSPENDED'),
  ended('ENDED'),
  terminated('TERMINATED'),
  cancelled('CANCELLED'),
  superseded('SUPERSEDED');

  const ContractStatus(this.apiName);

  final String apiName;

  static ContractStatus? fromApi(Object? raw) =>
      findByApiName(values, (status) => status.apiName, raw);
}
