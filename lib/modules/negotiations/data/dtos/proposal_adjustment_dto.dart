import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/negotiation_json.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

part 'proposal_adjustment_dto.freezed.dart';
part 'proposal_adjustment_dto.g.dart';

@Freezed(toJson: false)
abstract class ProposalAdjustmentDto
    with _$ProposalAdjustmentDto
    implements ProposalAdjustment {
  const factory ProposalAdjustmentDto({
    @JsonKey(readValue: readWholeAdjustment, fromJson: readKnownSuggestion)
    ProposalAdjustmentSuggestion? suggestion,
    String? note,
    @JsonKey(fromJson: readInstant) required DateTime createdAt,
    @JsonKey(fromJson: readOptionalInstant) DateTime? answeredAt,
  }) = _ProposalAdjustmentDto;

  factory ProposalAdjustmentDto.fromJson(Map<String, Object?> json) =>
      _$ProposalAdjustmentDtoFromJson(json);
}

// The field, beside the suggestion, says which shape the suggestion has.
Object? readWholeAdjustment(Map<dynamic, dynamic> json, String key) => json;

// A field this build does not know, or a suggestion that does not match its
// field, reads as "other", so one adjustment does not break the negotiation.
ProposalAdjustmentSuggestion? readKnownSuggestion(Object? raw) {
  try {
    return readSuggestion(requireJsonObject(raw));
  } on FormatException {
    return null;
  }
}

ProposalAdjustmentSuggestion? readSuggestion(Map<String, Object?> adjustment) {
  final field = ProposalAdjustmentField.fromApi(adjustment['field']);
  if (field == null || field == ProposalAdjustmentField.other) return null;
  final suggestion = requireJsonObject(adjustment['suggestion']);
  return switch (field) {
    ProposalAdjustmentField.price => PriceSuggestion(
      installmentAmountCents: readCents(suggestion['installmentAmount']),
    ),
    ProposalAdjustmentField.installments => InstallmentsSuggestion(
      installments: readInt(suggestion['installments']),
    ),
    ProposalAdjustmentField.period => PeriodSuggestion(
      startsOn: readCalendarDate(suggestion['startsOn']),
      endsOn: readCalendarDate(suggestion['endsOn']),
    ),
    ProposalAdjustmentField.schedule => ScheduleSuggestion(
      students: readEachJsonObject(suggestion['students'], readStudentWeek),
    ),
    ProposalAdjustmentField.other => null,
  };
}

StudentWeekSuggestion readStudentWeek(Map<String, Object?> student) {
  return StudentWeekSuggestion(
    dependentToken: readToken(student['dependentToken']),
    slots: readEachJsonObject(student['slots'], ScheduleSlotDto.fromJson),
  );
}
