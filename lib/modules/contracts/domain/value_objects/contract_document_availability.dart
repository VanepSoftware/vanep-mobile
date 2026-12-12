import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

// Whether the back has finished the contract PDF. It is not the PDF download
// state of the screens (ContractDocumentStatus).
enum ContractDocumentAvailability {
  pending('PENDING'),
  ready('READY'),
  failed('FAILED'),
  unknown('');

  const ContractDocumentAvailability(this.apiName);

  final String apiName;

  static ContractDocumentAvailability fromApi(Object? raw) =>
      findByApiName(values, (availability) => availability.apiName, raw) ??
      unknown;
}
