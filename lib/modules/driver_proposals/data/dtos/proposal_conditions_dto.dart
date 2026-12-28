import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';

part 'proposal_conditions_dto.freezed.dart';
part 'proposal_conditions_dto.g.dart';

@freezed
abstract class ProposalConditionsDto with _$ProposalConditionsDto {
  const factory ProposalConditionsDto({
    required ProposalAdjustmentPolicy adjustmentPolicy,
    required ProposalCancellationPolicy cancellationPolicy,
    String? vehicleToken,
    int? dueDay,
    int? enrollmentFeeCents,
  }) = _ProposalConditionsDto;

  const ProposalConditionsDto._();

  factory ProposalConditionsDto.fromJson(Map<String, Object?> json) =>
      _$ProposalConditionsDtoFromJson(json);

  factory ProposalConditionsDto.ofConditions(ProposalConditions conditions) {
    return ProposalConditionsDto(
      adjustmentPolicy: conditions.adjustmentPolicy,
      cancellationPolicy: conditions.cancellationPolicy,
      vehicleToken: conditions.vehicleToken,
      dueDay: conditions.dueDay,
      enrollmentFeeCents: conditions.enrollmentFeeCents,
    );
  }

  ProposalConditions toConditions() {
    return ProposalConditions(
      adjustmentPolicy: adjustmentPolicy,
      cancellationPolicy: cancellationPolicy,
      vehicleToken: vehicleToken,
      dueDay: dueDay,
      enrollmentFeeCents: enrollmentFeeCents,
    );
  }
}
