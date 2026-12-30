import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';

part 'driver_profile_dto.freezed.dart';
part 'driver_profile_dto.g.dart';

@freezed
abstract class DriverProfileVehicleDto
    with _$DriverProfileVehicleDto
    implements DriverProfileVehicle {
  const factory DriverProfileVehicleDto({
    required String token,
    required String brand,
    required String model,
    required int manufactureYear,
    required String color,
    required int capacity,
    @Default(false) bool hasAssistant,
    @JsonKey(name: 'photoFront') String? photoFrontUrl,
    @JsonKey(name: 'photoSide') String? photoSideUrl,
  }) = _DriverProfileVehicleDto;

  factory DriverProfileVehicleDto.fromJson(Map<String, Object?> json) =>
      _$DriverProfileVehicleDtoFromJson(json);
}

@freezed
abstract class DriverShiftVacancyDto
    with _$DriverShiftVacancyDto
    implements DriverShiftVacancy {
  const factory DriverShiftVacancyDto({
    required OperationShift shift,
    required int spots,
  }) = _DriverShiftVacancyDto;
}

@freezed
abstract class DriverRatingBreakdownDto
    with _$DriverRatingBreakdownDto
    implements DriverRatingBreakdown {
  const factory DriverRatingBreakdownDto({
    required int stars,
    required int count,
  }) = _DriverRatingBreakdownDto;

  factory DriverRatingBreakdownDto.fromJson(Map<String, Object?> json) =>
      _$DriverRatingBreakdownDtoFromJson(json);
}

@freezed
abstract class DriverProfileRatingDto
    with _$DriverProfileRatingDto
    implements DriverProfileRating {
  const factory DriverProfileRatingDto({
    required String authorName,
    required double rating,
    String? comment,
    required DateTime createdAt,
  }) = _DriverProfileRatingDto;

  factory DriverProfileRatingDto.fromJson(Map<String, Object?> json) =>
      _$DriverProfileRatingDtoFromJson(json);
}

@freezed
abstract class DriverProfileDto
    with _$DriverProfileDto
    implements DriverProfile {
  const factory DriverProfileDto({
    required String token,
    required String name,
    String? phone,
    @JsonKey(name: 'photo') String? photoUrl,
    double? rating,
    int? ratingCount,
    String? bio,
    int? experienceYears,
    @Default(false) bool available,
    @Default(false) bool verified,
    String? workStartTime,
    String? workEndTime,
    @JsonKey(fromJson: _weekdaysFromJson, toJson: _weekdaysToJson)
    @Default(<Weekday>[])
    List<Weekday> workDays,
    int? waitToleranceMinutes,
    @Default(<String>[]) List<String> serviceAreas,
    @Default(<DriverProfileVehicleDto>[])
    List<DriverProfileVehicleDto> vehicles,
    @JsonKey(fromJson: _shiftVacanciesFromJson, toJson: _shiftVacanciesToJson)
    @Default(<DriverShiftVacancyDto>[])
    List<DriverShiftVacancyDto> shiftVacancies,
    @Default(<DriverRatingBreakdownDto>[])
    List<DriverRatingBreakdownDto> ratingBreakdown,
    @Default(<DriverProfileRatingDto>[]) List<DriverProfileRatingDto> ratings,
  }) = _DriverProfileDto;

  factory DriverProfileDto.fromJson(Map<String, Object?> json) =>
      _$DriverProfileDtoFromJson(json);
}

// Unknown day names are dropped rather than failing the whole profile.
List<Weekday> _weekdaysFromJson(Object? raw) {
  if (raw is! List) return const [];
  return raw.map(Weekday.fromApi).whereType<Weekday>().toList();
}

List<String> _weekdaysToJson(List<Weekday> days) =>
    days.map((day) => Weekday.toApi(day)!).toList();

// A shift this version does not know is dropped rather than failing the profile.
List<DriverShiftVacancyDto> _shiftVacanciesFromJson(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw.whereType<Map<String, Object?>>())
      if ((OperationShift.fromApi(item['shift']), item['spots']) case (
        final shift?,
        final num spots,
      ))
        DriverShiftVacancyDto(shift: shift, spots: spots.toInt()),
  ];
}

List<Map<String, Object?>> _shiftVacanciesToJson(
  List<DriverShiftVacancyDto> vacancies,
) => [
  for (final vacancy in vacancies)
    {'shift': vacancy.shift.apiName, 'spots': vacancy.spots},
];
