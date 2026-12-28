import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// The conditions the driver keeps for the next proposals.
class ProposalConditions extends Equatable {
  const ProposalConditions({
    required this.vehicleToken,
    required this.dueDay,
    required this.adjustmentPolicy,
    required this.cancellationPolicy,
    this.enrollmentFeeCents,
  });

  factory ProposalConditions.ofDraft(ProposalDraft draft) {
    return ProposalConditions(
      vehicleToken: draft.vehicleToken,
      dueDay: draft.dueDay,
      enrollmentFeeCents: draft.enrollmentFeeCents,
      adjustmentPolicy: draft.adjustmentPolicy,
      cancellationPolicy: draft.cancellationPolicy,
    );
  }

  final String? vehicleToken;

  final int? dueDay;

  final int? enrollmentFeeCents;

  final ProposalAdjustmentPolicy adjustmentPolicy;

  final ProposalCancellationPolicy cancellationPolicy;

  ProposalDraft applyTo(ProposalDraft draft) {
    return draft
        .withVehicle(vehicleToken)
        .withDueDay(dueDay)
        .withEnrollmentFee(enrollmentFeeCents)
        .withAdjustmentPolicy(adjustmentPolicy)
        .withCancellationPolicy(cancellationPolicy);
  }

  @override
  List<Object?> get props => [
    vehicleToken,
    dueDay,
    enrollmentFeeCents,
    adjustmentPolicy,
    cancellationPolicy,
  ];
}
