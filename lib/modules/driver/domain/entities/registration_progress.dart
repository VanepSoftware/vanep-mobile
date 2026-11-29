enum RegistrationStep { personalData, van, documents, serviceAreas }

enum PersonalDataGap { basePrice, address }

enum DriverLicenseGap { missing, rejected, expired, category }

/// Driver registration as the back's onboarding summary reports it, plus the
/// service areas the app requires before sending it for review.
class RegistrationProgress {
  const RegistrationProgress({
    this.personalDataGaps = const [],
    this.hasVan = false,
    this.licenseGap,
    this.documentsSent = false,
    this.pendingDocumentCount = 0,
    this.hasServiceArea = false,
    this.submittedAt,
  }) : assert(pendingDocumentCount >= 0);

  final List<PersonalDataGap> personalDataGaps;
  final bool hasVan;
  final DriverLicenseGap? licenseGap;

  /// The back's documentsStep: every required personal document and a full
  /// set for at least one van are sent (approved or waiting for review).
  final bool documentsSent;

  /// Documents still to send, the CNH included: the personal ones plus those
  /// of the van closest to complete.
  final int pendingDocumentCount;
  final bool hasServiceArea;
  final DateTime? submittedAt;

  RegistrationProgress withServiceArea(bool hasServiceArea) =>
      RegistrationProgress(
        personalDataGaps: personalDataGaps,
        hasVan: hasVan,
        licenseGap: licenseGap,
        documentsSent: documentsSent,
        pendingDocumentCount: pendingDocumentCount,
        hasServiceArea: hasServiceArea,
        submittedAt: submittedAt,
      );

  bool isDone(RegistrationStep step) => switch (step) {
    RegistrationStep.personalData => personalDataGaps.isEmpty,
    RegistrationStep.van => hasVan,
    RegistrationStep.documents => licenseGap == null && documentsSent,
    RegistrationStep.serviceAreas => hasServiceArea,
  };

  RegistrationStep? get currentStep =>
      RegistrationStep.values.where((step) => !isDone(step)).firstOrNull;

  int get doneCount => RegistrationStep.values.where(isDone).length;

  /// The app sends only with every step done, service areas included, which
  /// the back does not require; the back still validates the submission.
  bool get readyToSubmit => currentStep == null;
}
