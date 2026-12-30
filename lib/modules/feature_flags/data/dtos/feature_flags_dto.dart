import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';

part 'feature_flags_dto.freezed.dart';
part 'feature_flags_dto.g.dart';

@freezed
abstract class FeatureFlagsDto with _$FeatureFlagsDto {
  const factory FeatureFlagsDto({
    @Default(<String, Object?>{}) Map<String, Object?> flags,
  }) = _FeatureFlagsDto;

  factory FeatureFlagsDto.fromJson(Map<String, Object?> json) =>
      _$FeatureFlagsDtoFromJson(json);
}

FeatureFlags featureFlagsFromJson(Map<String, Object?> json) {
  final dto = FeatureFlagsDto.fromJson(json);
  return FeatureFlags({
    for (final MapEntry(:key, :value) in dto.flags.entries)
      if (value == true) key,
  });
}
