import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/domain/postal_address.dart';

part 'postal_address_dto.freezed.dart';
part 'postal_address_dto.g.dart';

@Freezed(toJson: false)
abstract class PostalAddressDto
    with _$PostalAddressDto
    implements PostalAddress {
  const factory PostalAddressDto({
    @Default('') String street,
    String? number,
    String? complement,
    String? zipCode,
    String? neighborhood,
    @Default('') String cityName,
    @Default('') String stateUf,
  }) = _PostalAddressDto;

  factory PostalAddressDto.fromJson(Map<String, Object?> json) =>
      _$PostalAddressDtoFromJson(json);
}
