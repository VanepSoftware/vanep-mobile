import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/data/json_readers.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/pending_credential.dart';

part 'pending_credential_dto.freezed.dart';
part 'pending_credential_dto.g.dart';

@Freezed(toJson: false)
abstract class PendingCredentialDto
    with _$PendingCredentialDto
    implements PendingCredential {
  const factory PendingCredentialDto({
    @JsonKey(fromJson: readRequirementType) required DocumentType requirement,
    @Default(false) bool inReview,
  }) = _PendingCredentialDto;

  factory PendingCredentialDto.fromJson(Map<String, Object?> json) =>
      _$PendingCredentialDtoFromJson(json);
}

List<PendingCredentialDto>? readPendingCredentials(Object? raw) {
  if (raw == null) return null;
  return readKnownRequirements(raw).map(PendingCredentialDto.fromJson).toList();
}
