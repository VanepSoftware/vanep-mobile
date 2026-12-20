import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

abstract class Contract {
  String get token;

  ContractStatus? get status;

  String get clientName;

  String get driverName;

  String get driverToken;

  String? get vehicleToken;

  DateTime get startsOn;

  DateTime get endsOn;

  int get totalAmountCents;

  int get installments;

  int get installmentAmountCents;

  int get lastInstallmentAmountCents;

  int get dueDay;

  List<ContractItem> get items;

  int? get driverWaitToleranceMinutes;

  ContractDocumentInfo? get document;

  // Null on a contract created by the admin, which is never signed in the app.
  ContractSignature? get signature;

  DateTime get createdAt;
}

abstract class ContractItem {
  String get token;

  String get dependentToken;

  String get dependentName;

  int? get dependentAge;

  String get schoolName;

  PostalAddress? get schoolAddress;

  String get pickupStreet;

  String? get pickupNumber;

  String? get pickupComplement;

  String? get pickupNeighborhood;

  String get pickupCityName;

  String? get pickupStateUf;

  String? get pickupZipCode;

  List<ScheduleSlot> get slots;
}

abstract class ContractDocumentInfo {
  ContractDocumentAvailability get availability;

  int get templateVersion;

  // Only the back's READY document has a hash.
  String? get pdfSha256;

  DateTime get generatedAt;
}

extension ContractDocumentVersion on ContractDocumentInfo {
  // The PDF version to download, only once the back finished the PDF.
  String? get readyVersion =>
      availability == ContractDocumentAvailability.ready ? pdfSha256 : null;
}
