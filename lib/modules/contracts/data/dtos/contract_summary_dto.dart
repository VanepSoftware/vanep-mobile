import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_json.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';

part 'contract_summary_dto.freezed.dart';
part 'contract_summary_dto.g.dart';

@Freezed(toJson: false)
abstract class ContractSummaryVehicleDto
    with _$ContractSummaryVehicleDto
    implements ContractSummaryVehicle {
  const factory ContractSummaryVehicleDto({
    @Default('') String plate,
    @Default('') String model,
  }) = _ContractSummaryVehicleDto;

  factory ContractSummaryVehicleDto.fromJson(Map<String, Object?> json) =>
      _$ContractSummaryVehicleDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractSummaryItemDto
    with _$ContractSummaryItemDto
    implements ContractSummaryItem {
  const factory ContractSummaryItemDto({
    @JsonKey(fromJson: readText) required String dependentName,
    @JsonKey(fromJson: readText) required String schoolName,
    @JsonKey(fromJson: readWeekdays) required List<Weekday> weekdays,
  }) = _ContractSummaryItemDto;

  factory ContractSummaryItemDto.fromJson(Map<String, Object?> json) =>
      _$ContractSummaryItemDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractClauseDto
    with _$ContractClauseDto
    implements ContractClause {
  const factory ContractClauseDto({
    @JsonKey(fromJson: readClauseKey) required ContractClauseKey key,
    @JsonKey(fromJson: readText) required String title,
    @JsonKey(fromJson: readText) required String text,
  }) = _ContractClauseDto;

  factory ContractClauseDto.fromJson(Map<String, Object?> json) =>
      _$ContractClauseDtoFromJson(json);
}

@Freezed(toJson: false)
abstract class ContractSummaryDto
    with _$ContractSummaryDto
    implements ContractSummary {
  const factory ContractSummaryDto({
    @JsonKey(fromJson: readText) required String driverName,
    ContractSummaryVehicleDto? vehicle,
    @Default([]) List<ContractSummaryItemDto> items,
    @JsonKey(fromJson: readCalendarDate) required DateTime startsOn,
    @JsonKey(fromJson: readCalendarDate) required DateTime endsOn,
    @JsonKey(name: 'totalAmount', fromJson: readCents)
    required int totalAmountCents,
    @JsonKey(fromJson: readInt) required int installments,
    @JsonKey(name: 'installmentAmount', fromJson: readCents)
    required int installmentAmountCents,
    @JsonKey(name: 'lastInstallmentAmount', fromJson: readCents)
    required int lastInstallmentAmountCents,
    @JsonKey(fromJson: readInt) required int dueDay,
    @JsonKey(name: 'enrollmentFee', fromJson: readOptionalCents)
    int? enrollmentFeeCents,
    @JsonKey(fromJson: readClauses)
    @Default([])
    List<ContractClauseDto> clauses,
  }) = _ContractSummaryDto;

  factory ContractSummaryDto.fromJson(Map<String, Object?> json) =>
      _$ContractSummaryDtoFromJson(json);
}

List<ContractClauseDto> readClauses(Object? raw) =>
    readKnownClauses(raw).map(ContractClauseDto.fromJson).toList();
