import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/data/json_readers.dart';
import 'package:vanep_mobile/core/data/postal_address_dto.dart';
import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/unlinked_passenger.dart';

part 'unlinked_passenger_dto.freezed.dart';
part 'unlinked_passenger_dto.g.dart';

@Freezed(toJson: false)
abstract class UnlinkedPassengerDto
    with _$UnlinkedPassengerDto
    implements UnlinkedPassenger {
  const factory UnlinkedPassengerDto({
    @JsonKey(fromJson: readToken) required String token,
    @Default('') String name,
    @Default('') String schoolName,
    PostalAddressDto? schoolAddress,
    PostalAddressDto? address,
    @Default([]) List<ScheduleSlotDto> slots,
  }) = _UnlinkedPassengerDto;

  factory UnlinkedPassengerDto.fromJson(Map<String, Object?> json) =>
      _$UnlinkedPassengerDtoFromJson(json);
}
