import 'package:equatable/equatable.dart';

/// What the driver edits about the service, as the API keeps it. `PUT
/// /api/drivers/{token}` replaces all of it at once, so every field travels
/// back, edited or not.
class DriverProfessionalData extends Equatable {
  const DriverProfessionalData({
    required this.token,
    required this.displayName,
    required this.available,
    this.bio,
    this.cnpj,
    this.experienceYears,
    this.workStartTime,
    this.workEndTime,
    this.workDays = const [],
    this.waitToleranceMinutes,
  });

  final String token;
  final String displayName;
  final String? bio;
  final String? cnpj;
  final int? experienceYears;

  /// `HH:mm`.
  final String? workStartTime;
  final String? workEndTime;

  /// `DayOfWeek` names, `MONDAY` to `SUNDAY`.
  final List<String> workDays;
  final int? waitToleranceMinutes;
  final bool available;

  @override
  List<Object?> get props => [
    token,
    displayName,
    bio,
    cnpj,
    experienceYears,
    workStartTime,
    workEndTime,
    workDays,
    waitToleranceMinutes,
    available,
  ];
}

const weekDays = [
  'MONDAY',
  'TUESDAY',
  'WEDNESDAY',
  'THURSDAY',
  'FRIDAY',
  'SATURDAY',
  'SUNDAY',
];
