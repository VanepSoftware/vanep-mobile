import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';

DriverProfessionalData professionalDataFromJson(Map<String, dynamic> json) {
  final days = json['workDays'];
  return DriverProfessionalData(
    token: json['token'] as String? ?? '',
    displayName:
        json['displayName'] as String? ?? json['name'] as String? ?? '',
    bio: json['bio'] as String?,
    cnpj: json['cnpj'] as String?,
    experienceYears: (json['experienceYears'] as num?)?.toInt(),
    workStartTime: _hourAndMinute(json['workStartTime']),
    workEndTime: _hourAndMinute(json['workEndTime']),
    workDays: days is List
        ? [
            for (final day in days)
              if (day is String) day.toUpperCase(),
          ]
        : const [],
    waitToleranceMinutes: (json['waitToleranceMinutes'] as num?)?.toInt(),
    available: json['available'] as bool? ?? false,
  );
}

/// Every field goes, null included: the API overwrites what is missing.
Map<String, Object?> professionalDataToJson(DriverProfessionalData data) => {
  'displayName': data.displayName,
  'bio': data.bio,
  'cnpj': data.cnpj,
  'experienceYears': data.experienceYears,
  'workStartTime': data.workStartTime,
  'workEndTime': data.workEndTime,
  'workDays': data.workDays,
  'waitToleranceMinutes': data.waitToleranceMinutes,
  'available': data.available,
};

String? _hourAndMinute(Object? value) {
  if (value is! String || value.length < 5) return null;
  return value.substring(0, 5);
}
