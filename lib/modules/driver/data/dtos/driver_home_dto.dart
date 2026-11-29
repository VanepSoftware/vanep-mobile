import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';

class DriverOnboardingDto {
  const DriverOnboardingDto({
    required this.registration,
    required this.expiredDocument,
    required this.subscriptionBlocked,
    this.rejectionReason,
    this.progress = const RegistrationProgress(),
  });

  factory DriverOnboardingDto.fromJson(Map<String, Object?> json) {
    final pendingCnh = pendingItemsOf(json['cnhStep']);
    final expiredCnh = pendingCnh.contains('cnh_expired');

    final rawReason = json['rejectionReason'];
    final rejectionReason = rawReason is String && rawReason.trim().isNotEmpty
        ? rawReason.trim()
        : null;

    return DriverOnboardingDto(
      registration: RegistrationStatus.fromApi(json['approvalStatus']),
      expiredDocument: expiredCnh || json['expiredDocument'] == true,
      subscriptionBlocked: json['subscriptionBlocked'] == true,
      rejectionReason: rejectionReason,
      progress: progressFromJson(json),
    );
  }

  final RegistrationStatus registration;
  final bool expiredDocument;
  final bool subscriptionBlocked;
  final String? rejectionReason;

  /// Service areas come from another endpoint; [DriverHomeDto.compose] adds them.
  final RegistrationProgress progress;

  static RegistrationProgress progressFromJson(Map<String, Object?> json) {
    final profile = json['profileStep'];
    final cnh = json['cnhStep'];
    final documents = json['documentsStep'];
    final licenseGap = isCompleted(cnh)
        ? null
        : licenseGapOf(pendingItemsOf(cnh));
    return RegistrationProgress(
      personalDataGaps: isCompleted(profile)
          ? const []
          : personalDataGapsOf(pendingItemsOf(profile)),
      hasVan: isCompleted(json['vehicleStep']),
      licenseGap: licenseGap,
      documentsSent: isCompleted(documents),
      pendingDocumentCount:
          (licenseGap == null ? 0 : 1) + pendingDocumentsOf(documents),
      submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? '')
          ?.toLocal(),
    );
  }

  static bool isCompleted(Object? step) =>
      step is Map && step['completed'] == true;

  static List<String> pendingItemsOf(Object? step) {
    if (step is! Map) return const [];
    final items = step['pendingItems'];
    if (items is! List) return const [];
    return [for (final item in items) item.toString().trim().toLowerCase()];
  }

  // An incomplete step without a known item still counts as incomplete.
  static List<PersonalDataGap> personalDataGapsOf(List<String> items) {
    final gaps = [
      if (items.contains('city')) PersonalDataGap.address,
      if (items.contains('baseprice')) PersonalDataGap.basePrice,
    ];
    return gaps.isEmpty ? const [PersonalDataGap.address] : gaps;
  }

  static DriverLicenseGap licenseGapOf(List<String> items) {
    if (items.contains('cnh_rejected')) return DriverLicenseGap.rejected;
    if (items.contains('cnh_expired')) return DriverLicenseGap.expired;
    if (items.contains('cnh_category')) return DriverLicenseGap.category;
    return DriverLicenseGap.missing;
  }

  // Personal documents still to send plus those of the van closest to complete,
  // since the back asks for one complete van.
  static int pendingDocumentsOf(Object? step) {
    if (step is! Map || step['completed'] == true) return 0;
    final missingDriverTypes = step['missingDriverTypes'];
    final personal = missingDriverTypes is List ? missingDriverTypes.length : 0;
    final vehicles = step['vehicles'];
    final vanCounts = [
      if (vehicles is List)
        for (final vehicle in vehicles.whereType<Map>())
          switch (vehicle['missingTypes']) {
            final List missing => missing.length,
            _ => 0,
          },
    ];
    final van = vanCounts.isEmpty
        ? 0
        : vanCounts.reduce((a, b) => a < b ? a : b);
    return personal + van;
  }
}

class DriverTripDto {
  const DriverTripDto({
    required this.token,
    required this.shift,
    required this.status,
    required this.outsideWorkWindow,
  });

  factory DriverTripDto.fromJson(Map<String, Object?> json) {
    final shift = (json['shift'] as String? ?? '').trim().toUpperCase();
    return DriverTripDto(
      token: (json['token'] as String? ?? shift).trim(),
      shift: shift,
      status: TripStatus.fromApi(json['status']),
      outsideWorkWindow: json['outsideWorkWindow'] == true,
    );
  }

  final String token;
  final String shift;
  final TripStatus? status;
  final bool outsideWorkWindow;

  int get shiftOrder => switch (shift) {
    'MORNING' => 0,
    'AFTERNOON' => 1,
    'NIGHT' => 2,
    'FULLTIME' => 3,
    _ => 4,
  };

  Trip? toDomain() {
    final domainStatus = status;
    if (domainStatus == null) return null;
    return Trip(id: token, status: domainStatus, label: shift, shift: shift);
  }
}

/// Total students of the driver, from GET /api/drivers/me/occupancy.
int? driverStudentsFromJson(Map<String, dynamic>? json) {
  final students = json?['students'];
  if (students is! num || students < 0) return null;
  return students.toInt();
}

/// Families linked to the driver in the app, from GET /api/drivers/me/families.
int? driverFamiliesFromJson(Map<String, dynamic>? json) {
  final total = json?['total'];
  if (total is! num || total < 0) return null;
  return total.toInt();
}

class DriverHomeDto {
  const DriverHomeDto._();

  static DriverHomeData compose({
    required DriverOnboardingDto onboarding,
    bool hasServiceArea = false,
    List<DriverTripDto> trips = const [],
    List<Map<String, Object?>> clientLinks = const [],
    int? students,
    int? families,
  }) {
    final validTrips = trips.where((t) => t.status != null).toList()
      ..sort((a, b) => a.shiftOrder.compareTo(b.shiftOrder));

    DriverTripDto? selectedDto;
    String? laterShiftLabel;

    final inProgress = validTrips
        .where((t) => t.status == TripStatus.inProgress)
        .firstOrNull;
    final scheduled = validTrips
        .where((t) => t.status == TripStatus.notStarted)
        .firstOrNull;
    final completedList = validTrips
        .where((t) => t.status == TripStatus.completed)
        .toList();

    if (inProgress != null) {
      selectedDto = inProgress;
    } else if (completedList.isNotEmpty && scheduled != null) {
      final lastCompleted = completedList.last;
      if (scheduled.shiftOrder > lastCompleted.shiftOrder) {
        selectedDto = lastCompleted;
        laterShiftLabel = scheduled.shift;
      } else {
        selectedDto = scheduled;
      }
    } else if (scheduled != null) {
      selectedDto = scheduled;
    } else if (completedList.isNotEmpty) {
      selectedDto = completedList.last;
    }

    final activeStudents = clientLinks.where((link) {
      final status = (link['status'] as String? ?? '').trim().toUpperCase();
      return status == 'ACTIVE';
    }).length;

    return DriverHomeData(
      registration: onboarding.registration,
      subscriptionBlocked: onboarding.subscriptionBlocked,
      expiredDocument: onboarding.expiredDocument,
      rejectionReason: onboarding.rejectionReason,
      progress: onboarding.progress.withServiceArea(hasServiceArea),
      todayTrip: selectedDto?.toDomain(),
      laterShiftLabel: laterShiftLabel,
      studentCount: students ?? activeStudents,
      familiesInApp: families,
      // TODO(VAN-66): Map nextConfirmation and contactLabel when the API supplies
      // stops and contact details; enable confirmation after its endpoint exists.
      nextConfirmation: null,
      contactLabel: null,
      outsideWorkingHours: selectedDto?.outsideWorkWindow ?? false,
    );
  }
}
