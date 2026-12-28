import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/requirement_status.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

enum PersonalAddressStatus { unknown, present, missing }

String? resolveProposalVehicle(String? vehicleToken, List<DriverVan> vans) {
  if (vans.any((van) => van.token == vehicleToken)) return vehicleToken;
  return vans.length == 1 ? vans.single.token : null;
}

// The chosen van was blocked and the composer picked the only offerable one by
// itself, so the driver must be told.
class VanSwap extends Equatable {
  const VanSwap({
    required this.previous,
    required this.chosen,
    required this.reason,
  });

  final DriverVan previous;

  final DriverVan chosen;

  final CredentialIssue reason;

  @override
  List<Object?> get props => [previous, chosen, reason];
}

class ProposalComposerSetup extends Equatable {
  const ProposalComposerSetup({
    required this.request,
    required this.vans,
    required this.draft,
    this.previousVersion,
    this.compliance,
    this.personalAddress = PersonalAddressStatus.unknown,
    this.recordedVanSwap,
    this.seatsByVan = const {},
    this.hasDefaultConditions = false,
  });

  final DriverServiceRequest request;

  // Null for the first proposal of the request.
  final Proposal? previousVersion;

  final List<DriverVan> vans;

  final ProposalDraft draft;

  final DriverCompliance? compliance;

  final PersonalAddressStatus personalAddress;

  final VanSwap? recordedVanSwap;

  final Map<String, List<ShiftSeats>> seatsByVan;

  // The draft started with the conditions of the driver's last proposal.
  final bool hasDefaultConditions;

  bool get isNewVersion => previousVersion != null;

  VanSwap? get vanSwap {
    final swap = recordedVanSwap;
    if (swap == null || swap.chosen.token != draft.vehicleToken) return null;
    return swap;
  }

  List<VanOption> get vanOptions =>
      buildVanOptions(vans, compliance: compliance, seatsByVan: seatsByVan);

  DriverVan? get chosenVan => findVan(draft.vehicleToken);

  List<DriverVan> get offerableVans => [
    for (final van in vans)
      if (blockingIssuesOf(compliance, van).isEmpty) van,
  ];

  List<BlockedDocument> get blockedDocuments {
    final driverRequirements =
        compliance?.driverRequirements ?? const <RequirementStatus>[];
    return [
      if (offerEligibilityOf(null, driverRequirements) case OfferBlocked(
        :final issues,
      ))
        for (final issue in issues) BlockedDocument.ofIssue(issue),
      if (offerableVans.isEmpty)
        for (final van in vans)
          for (final issue in blockingIssuesOf(compliance, van))
            BlockedDocument.ofIssue(issue, van: van),
    ];
  }

  // Null when nothing the app knows keeps the proposal from going.
  SendObstacle? get sendObstacle {
    if (vans.isEmpty) return const MissingVan();
    final documents = blockedDocuments;
    if (documents.isNotEmpty) return BlockedDocuments(documents);
    if (personalAddress == PersonalAddressStatus.missing) {
      return const MissingPersonalAddress();
    }
    return null;
  }

  // The documents that only wait for Vanep's review: they do not hold the
  // proposal back, only the family's acceptance.
  List<CredentialIssue> get reviewIssues {
    final compliance = this.compliance;
    if (compliance == null) return const [];
    final van = chosenVan;
    final eligibility = offerEligibilityOf(
      van == null ? null : findVehicleCompliance(compliance, van),
      compliance.driverRequirements,
    );
    return switch (eligibility) {
      OfferAwaitingReview(:final issues) => issues,
      _ => const [],
    };
  }

  // The back names the documents it refused; what the app knows completes them.
  BlockedDocuments describeRefusedDocuments(List<DocumentType> types) {
    final van = chosenVan;
    return BlockedDocuments([
      for (final type in types)
        if (type.kind == DocumentKind.vehicleDocument)
          describeRefusedDocument(
            type,
            van == null
                ? null
                : findVehicleCompliance(compliance, van)?.requirements,
            van: van,
          )
        else
          describeRefusedDocument(type, compliance?.driverRequirements),
    ]);
  }

  ProposalComposerSetup withVans(List<DriverVan> vans) =>
      copyWith(vans: vans).withOfferableVehicle();

  ProposalComposerSetup withCompliance(DriverCompliance compliance) =>
      copyWith(compliance: compliance).withOfferableVehicle();

  ProposalComposerSetup withPersonalAddress(PersonalAddressStatus status) =>
      copyWith(personalAddress: status);

  ProposalComposerSetup withDraft(ProposalDraft draft) =>
      copyWith(draft: draft);

  ProposalComposerSetup withSeats(Map<String, List<ShiftSeats>> seatsByVan) =>
      copyWith(seatsByVan: seatsByVan);

  ProposalComposerSetup withOfferableVehicle() {
    final resolved = resolveProposalVehicle(draft.vehicleToken, offerableVans);
    return copyWith(
      draft: draft.withVehicle(resolved),
      recordedVanSwap: findVanSwap(draft.vehicleToken, resolved),
    );
  }

  VanSwap? findVanSwap(String? previousToken, String? chosenToken) {
    if (previousToken == null || chosenToken == previousToken) {
      return recordedVanSwap;
    }
    final previous = findVan(previousToken);
    final chosen = findVan(chosenToken);
    final eligibility = previous == null
        ? null
        : vanEligibilityOf(compliance, previous);
    if (previous == null || chosen == null || eligibility is! OfferBlocked) {
      return recordedVanSwap;
    }
    return VanSwap(
      previous: previous,
      chosen: chosen,
      reason: eligibility.firstIssue,
    );
  }

  DriverVan? findVan(String? token) {
    for (final van in vans) {
      if (van.token == token) return van;
    }
    return null;
  }

  ProposalComposerSetup copyWith({
    List<DriverVan>? vans,
    ProposalDraft? draft,
    DriverCompliance? compliance,
    PersonalAddressStatus? personalAddress,
    VanSwap? recordedVanSwap,
    Map<String, List<ShiftSeats>>? seatsByVan,
  }) {
    return ProposalComposerSetup(
      request: request,
      previousVersion: previousVersion,
      vans: vans ?? this.vans,
      draft: draft ?? this.draft,
      compliance: compliance ?? this.compliance,
      personalAddress: personalAddress ?? this.personalAddress,
      recordedVanSwap: recordedVanSwap ?? this.recordedVanSwap,
      seatsByVan: seatsByVan ?? this.seatsByVan,
      hasDefaultConditions: hasDefaultConditions,
    );
  }

  @override
  List<Object?> get props => [
    request,
    previousVersion,
    vans,
    draft,
    compliance,
    personalAddress,
    recordedVanSwap,
    seatsByVan,
    hasDefaultConditions,
  ];
}

BlockedDocument describeRefusedDocument(
  DocumentType type,
  List<RequirementStatus>? requirements, {
  DriverVan? van,
}) {
  for (final requirement in requirements ?? const <RequirementStatus>[]) {
    if (requirement.type != type) continue;
    if (credentialIssueOf(requirement) case final issue?) {
      return BlockedDocument.ofIssue(issue, van: van);
    }
  }
  return BlockedDocument(type: type, van: van);
}
