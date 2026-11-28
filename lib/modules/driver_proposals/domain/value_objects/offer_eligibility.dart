import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/requirement_status.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/vehicle_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';

class CredentialIssue extends Equatable {
  const CredentialIssue(this.type, this.situation);

  final DocumentType type;

  final DocumentSituation situation;

  bool get isInReview => situation == DocumentSituation.inReview;

  @override
  List<Object?> get props => [type, situation];
}

sealed class OfferEligibility extends Equatable {
  const OfferEligibility();

  @override
  List<Object?> get props => const [];
}

final class OfferEligible extends OfferEligibility {
  const OfferEligible();
}

final class OfferAwaitingReview extends OfferEligibility {
  const OfferAwaitingReview(this.issues);

  final List<CredentialIssue> issues;

  @override
  List<Object?> get props => [issues];
}

final class OfferBlocked extends OfferEligibility {
  const OfferBlocked(this.issues);

  final List<CredentialIssue> issues;

  CredentialIssue get firstIssue => issues.first;

  @override
  List<Object?> get props => [issues];
}

// Mirrors the send rule of the back: a credential that only waits for Vanep's
// review does not hold the proposal; one that depends on the driver does.
// Display only: the back's 422 stays the authority.
OfferEligibility offerEligibilityOf(
  VehicleCompliance? vehicle,
  List<RequirementStatus> driverRequirements,
) {
  final issues = [
    for (final requirement in [
      ...?vehicle?.requirements,
      ...driverRequirements,
    ])
      ?credentialIssueOf(requirement),
  ];
  final blocked = [
    for (final issue in issues)
      if (!issue.isInReview) issue,
  ];
  if (blocked.isNotEmpty) return OfferBlocked(blocked);
  if (issues.isNotEmpty) return OfferAwaitingReview(issues);
  return const OfferEligible();
}

CredentialIssue? credentialIssueOf(RequirementStatus requirement) {
  if (requirement.optional) return null;
  final situation = switch (requirement.state) {
    ComplianceState.approved => null,
    ComplianceState.pending => DocumentSituation.inReview,
    _ when requirement.pending != null => DocumentSituation.inReview,
    ComplianceState.expired => DocumentSituation.expired,
    ComplianceState.rejected => DocumentSituation.rejected,
    ComplianceState.missing => DocumentSituation.missing,
  };
  return situation == null
      ? null
      : CredentialIssue(requirement.type, situation);
}
