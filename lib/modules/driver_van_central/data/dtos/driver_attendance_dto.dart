import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';
import 'package:vanep_mobile/modules/profile/domain/value_objects/driver_approval_status.dart';

part 'driver_attendance_dto.freezed.dart';
part 'driver_attendance_dto.g.dart';

@freezed
abstract class DriverAttendanceDto
    with _$DriverAttendanceDto
    implements DriverAttendance {
  const factory DriverAttendanceDto({
    @JsonKey(name: 'available') required bool acceptingStudents,
    @JsonKey(
      name: 'approvalStatus',
      fromJson: approvedFromStatus,
      toJson: statusFromApproved,
    )
    @Default(false)
    bool approved,
    @JsonKey(
      name: 'basePrice',
      fromJson: centsFromPrice,
      toJson: priceFromCents,
    )
    int? basePriceCents,
  }) = _DriverAttendanceDto;

  factory DriverAttendanceDto.fromJson(Map<String, Object?> json) =>
      _$DriverAttendanceDtoFromJson(json);
}

bool approvedFromStatus(Object? status) =>
    DriverApprovalStatus.fromApi(status) == DriverApprovalStatus.approved;

String? statusFromApproved(bool approved) => DriverApprovalStatus.toApi(
  approved ? DriverApprovalStatus.approved : DriverApprovalStatus.pending,
);

int? centsFromPrice(num? price) => price == null ? null : (price * 100).round();

double? priceFromCents(int? cents) => cents == null ? null : cents / 100;
