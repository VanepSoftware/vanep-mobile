import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/requirement_status.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/vehicle_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/submission_status.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

class CredentialIssue extends Equatable {
  const CredentialIssue(this.type, this.situation, {this.expiredOn});

  final DocumentType type;

  final DocumentSituation situation;

  final DateTime? expiredOn;

  bool get isInReview => situation == DocumentSituation.inReview;

  @override
  List<Object?> get props => [type, situation, expiredOn];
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
  return eligibilityOfIssues([
    for (final requirement in [
      ...?vehicle?.requirements,
      ...driverRequirements,
    ])
      ?credentialIssueOf(requirement),
  ]);
}

// A van the compliance does not list yet has none of its documents sent.
OfferEligibility offerEligibilityOfUnlistedVan(
  List<RequirementStatus> driverRequirements,
) {
  return eligibilityOfIssues([
    for (final type in DocumentType.values)
      if (type.kind == DocumentKind.vehicleDocument)
        CredentialIssue(type, DocumentSituation.missing),
    for (final requirement in driverRequirements)
      ?credentialIssueOf(requirement),
  ]);
}

OfferEligibility eligibilityOfIssues(List<CredentialIssue> issues) {
  final blocked = [
    for (final issue in issues)
      if (!issue.isInReview) issue,
  ];
  if (blocked.isNotEmpty) return OfferBlocked(blocked);
  if (issues.isNotEmpty) return OfferAwaitingReview(issues);
  return const OfferEligible();
}

CredentialIssue? credentialIssueOf(RequirementStatus requirement) {
  if (requirement.optional || requirement.satisfied) return null;
  final situation = awaitsReview(requirement)
      ? DocumentSituation.inReview
      : switch (requirement.state) {
          ComplianceState.expired => DocumentSituation.expired,
          ComplianceState.rejected => DocumentSituation.rejected,
          _ => DocumentSituation.missing,
        };
  return CredentialIssue(
    requirement.type,
    situation,
    expiredOn: situation == DocumentSituation.expired
        ? requirement.current?.expiresAt
        : null,
  );
}

VehicleCompliance? findVehicleCompliance(
  DriverCompliance? compliance,
  DriverVan van,
) {
  for (final vehicle in compliance?.vehicles ?? const <VehicleCompliance>[]) {
    if (vehicle.token == van.token) return vehicle;
  }
  return null;
}

// Only the van's own documents: the driver's block every van alike and are
// told once, apart from the vans. Without the compliance no van is blocked.
OfferEligibility vanEligibilityOf(DriverCompliance? compliance, DriverVan van) {
  if (compliance == null) return const OfferEligible();
  final vehicle = findVehicleCompliance(compliance, van);
  if (vehicle == null) return offerEligibilityOfUnlistedVan(const []);
  return offerEligibilityOf(vehicle, const []);
}

List<CredentialIssue> blockingIssuesOf(
  DriverCompliance? compliance,
  DriverVan van,
) {
  return switch (vanEligibilityOf(compliance, van)) {
    OfferBlocked(:final issues) => issues,
    _ => const [],
  };
}

// The back only reviews a pending submission that has its file.
bool awaitsReview(RequirementStatus requirement) {
  return [requirement.pending, requirement.current].any(
    (submission) =>
        submission != null &&
        submission.status == SubmissionStatus.pending &&
        submission.file != null,
  );
}
