import 'package:vanep_mobile/modules/contracts/data/dtos/contract_json.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

abstract final class SignatureLinkDto {
  static SignatureLink fromJson(Map<String, Object?> json) {
    return SignatureLink(
      url: readSecureWebAddress(json['url']),
      deadlineAt: readOptionalInstant(json['deadlineAt']),
    );
  }
}
