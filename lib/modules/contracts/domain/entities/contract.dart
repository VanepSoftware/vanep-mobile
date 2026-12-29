import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

abstract class Contract {
  String get token;

  ContractStatus? get status;

  String get clientToken;

  String get clientName;

  // Only the driver gets it, once both signed.
  String? get clientPhone;

  // The legal name, as in the signed document.
  String get driverName;

  String get driverDisplayName;

  String get driverToken;

  String? get vehicleToken;

  // Null for the client until both signed, and when the driver has no van.
  ContractVehicle? get vehicle;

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

  // When the contract reached a final status; null while it is in progress.
  DateTime? get closedAt;

  DateTime get createdAt;
}

abstract class ContractVehicle {
  String get plate;

  String get brand;

  String get model;

  int? get manufactureYear;

  String get color;

  String? get photoFrontUrl;

  String? get photoSideUrl;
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
