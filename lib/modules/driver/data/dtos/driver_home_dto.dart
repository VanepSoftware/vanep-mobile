import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';

class DriverOnboardingDto {
  const DriverOnboardingDto({
    required this.registration,
    required this.expiredDocument,
    required this.subscriptionBlocked,
    this.rejectionReason,
  });

  factory DriverOnboardingDto.fromJson(Map<String, Object?> json) {
    final cnhStep = json['cnhStep'];
    final pendingCnh = cnhStep is Map
        ? (cnhStep['pendingItems'] as List<dynamic>? ?? const [])
        : const <dynamic>[];
    final expiredCnh = pendingCnh.any(
      (item) => item.toString().toLowerCase() == 'cnh_expired',
    );

    final rawReason = json['rejectionReason'];
    final rejectionReason = rawReason is String && rawReason.trim().isNotEmpty
        ? rawReason.trim()
        : null;

    return DriverOnboardingDto(
      registration: RegistrationStatus.fromApi(json['approvalStatus']),
      expiredDocument: expiredCnh || json['expiredDocument'] == true,
      subscriptionBlocked: json['subscriptionBlocked'] == true,
      rejectionReason: rejectionReason,
    );
  }

  final RegistrationStatus registration;
  final bool expiredDocument;
  final bool subscriptionBlocked;
  final String? rejectionReason;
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
