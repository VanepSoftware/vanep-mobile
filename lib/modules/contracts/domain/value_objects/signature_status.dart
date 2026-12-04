import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

enum SignatureStatus {
  notSent('NOT_SENT'),
  awaitingClient('AWAITING_CLIENT'),
  awaitingDriver('AWAITING_DRIVER'),
  finishing('FINISHING'),
  signed('SIGNED'),
  cancelled('CANCELLED');

  const SignatureStatus(this.apiName);

  final String apiName;

  static SignatureStatus? fromApi(Object? raw) =>
      findByApiName(values, (status) => status.apiName, raw);
}
