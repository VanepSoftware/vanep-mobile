import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

enum SignatureSendFailureCode {
  invalidClientEmail('INVALID_CLIENT_EMAIL'),
  invalidDriverEmail('INVALID_DRIVER_EMAIL'),
  invalidSignerEmail('INVALID_SIGNER_EMAIL'),
  unknown('');

  const SignatureSendFailureCode(this.apiName);

  final String apiName;

  static SignatureSendFailureCode? fromApi(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    return findByApiName(values, (code) => code.apiName, raw) ?? unknown;
  }
}
