import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_summary.dart';

// A credential that depends on the driver holds the proposal on their side;
// one that only waits for Vanep's review keeps it waiting for the family.
class CredentialHold extends Equatable {
  const CredentialHold({
    required this.first,
    required this.dependsOnDriver,
    required this.othersCount,
  });

  final DocumentType first;

  final bool dependsOnDriver;

  final int othersCount;

  @override
  List<Object?> get props => [first, dependsOnDriver, othersCount];
}

CredentialHold? credentialHoldOf(ProposalSummary? proposal) {
  final pending = proposal?.pendingCredentials ?? const [];
  if (pending.isEmpty) return null;
  final ofDriver = [
    for (final credential in pending)
      if (!credential.inReview) credential,
  ];
  final first = ofDriver.isEmpty ? pending.first : ofDriver.first;
  return CredentialHold(
    first: first.requirement,
    dependsOnDriver: ofDriver.isNotEmpty,
    othersCount: pending.length - 1,
  );
}

bool isHeldByDriver(ProposalSummary? proposal) =>
    credentialHoldOf(proposal)?.dependsOnDriver ?? false;
