import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

String documentTypeLabel(AppLocalizations l10n, DocumentType type) {
  return switch (type) {
    DocumentType.driverLicense => l10n.documentTypeDriverLicense,
    DocumentType.schoolDriverCourse => l10n.documentTypeSchoolDriverCourse,
    DocumentType.criminalRecord => l10n.documentTypeCriminalRecord,
    DocumentType.municipalAuthorization =>
      l10n.documentTypeMunicipalAuthorization,
    DocumentType.vehicleRegistration => l10n.documentTypeVehicleRegistration,
    DocumentType.vehicleInspection => l10n.documentTypeVehicleInspection,
    DocumentType.schoolVehicleAuthorization =>
      l10n.documentTypeSchoolVehicleAuthorization,
  };
}
