import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/requirement_status.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/vehicle_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

enum PersonalAddressStatus { unknown, present, missing }

String? resolveProposalVehicle(String? vehicleToken, List<DriverVan> vans) {
  if (vans.any((van) => van.token == vehicleToken)) return vehicleToken;
  return vans.length == 1 ? vans.single.token : null;
}

class BlockedCredential extends Equatable {
  const BlockedCredential({required this.type, this.situation, this.van});

  final DocumentType type;

  final DocumentSituation? situation;

  final DriverVan? van;

  @override
  List<Object?> get props => [type, situation, van];
}

// A document that keeps the proposal from going: the driver's own, or one of
// a van's when no van can go in the proposal.
class SendBlocker extends Equatable {
  const SendBlocker(this.issue, {this.van});

  final CredentialIssue issue;

  final DriverVan? van;

  @override
  List<Object?> get props => [issue, van];
}

// The van of the previous version was blocked and the composer picked the
// only offerable one by itself, so the driver must be told.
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
    this.compliance,
    this.personalAddress = PersonalAddressStatus.unknown,
    this.recordedVanSwap,
    this.occupancies = const {},
  });

  factory ProposalComposerSetup.from({
    required DriverServiceRequest request,
    required List<DriverVan> vans,
    Proposal? previousVersion,
    DriverCompliance? compliance,
    PersonalAddressStatus personalAddress = PersonalAddressStatus.unknown,
    Map<String, DriverOccupancy> occupancies = const {},
  }) {
    final draft = previousVersion == null
        ? ProposalDraft.fromRequest(request)
        : ProposalDraft.fromProposal(previousVersion, request);
    return ProposalComposerSetup(
      request: request,
      vans: vans,
      draft: draft,
      compliance: compliance,
      personalAddress: personalAddress,
      occupancies: occupancies,
    ).withOfferableVehicle();
  }

  final DriverServiceRequest request;

  final VanSwap? recordedVanSwap;

  VanSwap? get vanSwap {
    final swap = recordedVanSwap;
    if (swap == null || swap.chosen.token != draft.vehicleToken) return null;
    return swap;
  }

  final List<DriverVan> vans;

  final ProposalDraft draft;

  final DriverCompliance? compliance;

  final PersonalAddressStatus personalAddress;

  final Map<String, DriverOccupancy> occupancies;

  List<ShiftSeats> get requestedShiftSeats {
    final van = chosenVan;
    return findRequestedShiftSeats(
      van: van,
      occupancy: van == null ? null : occupancies[van.token],
      items: request.items,
      students: null,
    );
  }

  bool get hasNoVan => vans.isEmpty;

  bool get choosesVan => vans.length > 1;

  bool get lacksPersonalAddress =>
      personalAddress == PersonalAddressStatus.missing;

  DriverVan? get chosenVan {
    for (final van in vans) {
      if (van.token == draft.vehicleToken) return van;
    }
    return null;
  }

  List<DriverVan> get offerableVans => [
    for (final van in vans)
      if (canOffer(van)) van,
  ];

  VehicleCompliance? vehicleComplianceOf(DriverVan van) {
    for (final vehicle in compliance?.vehicles ?? const <VehicleCompliance>[]) {
      if (vehicle.token == van.token) return vehicle;
    }
    return null;
  }

  OfferEligibility eligibilityOf(DriverVan van) {
    final compliance = this.compliance;
    if (compliance == null) return const OfferEligible();
    final vehicle = vehicleComplianceOf(van);
    if (vehicle == null) {
      return offerEligibilityOfUnlistedVan(compliance.driverRequirements);
    }
    return offerEligibilityOf(vehicle, compliance.driverRequirements);
  }

  // Only the van's own documents: the driver's block every van alike and are
  // told once, apart from the vans.
  OfferEligibility vanEligibilityOf(DriverVan van) {
    if (compliance == null) return const OfferEligible();
    final vehicle = vehicleComplianceOf(van);
    if (vehicle == null) return offerEligibilityOfUnlistedVan(const []);
    return offerEligibilityOf(vehicle, const []);
  }

  List<CredentialIssue> blockingIssuesOf(DriverVan van) {
    return switch (vanEligibilityOf(van)) {
      OfferBlocked(:final issues) => issues,
      _ => const [],
    };
  }

  List<CredentialIssue> get driverBlockingIssues {
    final compliance = this.compliance;
    if (compliance == null) return const [];
    return switch (offerEligibilityOf(null, compliance.driverRequirements)) {
      OfferBlocked(:final issues) => issues,
      _ => const [],
    };
  }

  bool canOffer(DriverVan van) => vanEligibilityOf(van) is! OfferBlocked;

  List<SendBlocker> get sendBlockers => [
    for (final issue in driverBlockingIssues) SendBlocker(issue),
    if (offerableVans.isEmpty)
      for (final van in vans)
        for (final issue in blockingIssuesOf(van)) SendBlocker(issue, van: van),
  ];

  List<CredentialIssue> get reviewIssues {
    final compliance = this.compliance;
    if (compliance == null) return const [];
    final van = chosenVan;
    final eligibility = van == null
        ? offerEligibilityOf(null, compliance.driverRequirements)
        : eligibilityOf(van);
    return switch (eligibility) {
      OfferAwaitingReview(:final issues) => issues,
      _ => const [],
    };
  }

  List<BlockedCredential> blockedCredentialsOf(List<DocumentType> types) {
    final van = chosenVan;
    return [
      for (final type in types)
        type.kind == DocumentKind.vehicleDocument
            ? BlockedCredential(
                type: type,
                van: van,
                situation: situationOf(
                  type,
                  van == null ? null : vehicleComplianceOf(van)?.requirements,
                ),
              )
            : BlockedCredential(
                type: type,
                situation: situationOf(type, compliance?.driverRequirements),
              ),
    ];
  }

  ProposalComposerSetup withVans(List<DriverVan> vans) =>
      copyWith(vans: vans).withOfferableVehicle();

  ProposalComposerSetup withCompliance(DriverCompliance compliance) =>
      copyWith(compliance: compliance).withOfferableVehicle();

  ProposalComposerSetup withPersonalAddress(PersonalAddressStatus status) =>
      copyWith(personalAddress: status);

  ProposalComposerSetup withDraft(ProposalDraft draft) =>
      copyWith(draft: draft);

  ProposalComposerSetup withOccupancies(
    Map<String, DriverOccupancy> occupancies,
  ) => copyWith(occupancies: occupancies);

  ProposalComposerSetup withOfferableVehicle() {
    final resolved = resolveProposalVehicle(draft.vehicleToken, offerableVans);
    return copyWith(
      draft: draft.withVehicle(resolved),
      recordedVanSwap: vanSwapOf(draft.vehicleToken, resolved),
    );
  }

  VanSwap? vanSwapOf(String? previousToken, String? chosenToken) {
    if (previousToken == null || chosenToken == previousToken) {
      return recordedVanSwap;
    }
    final previous = vanOfToken(previousToken);
    final chosen = vanOfToken(chosenToken);
    final eligibility = previous == null ? null : vanEligibilityOf(previous);
    if (previous == null || chosen == null || eligibility is! OfferBlocked) {
      return recordedVanSwap;
    }
    return VanSwap(
      previous: previous,
      chosen: chosen,
      reason: eligibility.firstIssue,
    );
  }

  DriverVan? vanOfToken(String? token) {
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
    Map<String, DriverOccupancy>? occupancies,
  }) {
    return ProposalComposerSetup(
      request: request,
      vans: vans ?? this.vans,
      draft: draft ?? this.draft,
      compliance: compliance ?? this.compliance,
      personalAddress: personalAddress ?? this.personalAddress,
      recordedVanSwap: recordedVanSwap ?? this.recordedVanSwap,
      occupancies: occupancies ?? this.occupancies,
    );
  }

  @override
  List<Object?> get props => [
    request,
    vans,
    draft,
    compliance,
    personalAddress,
    recordedVanSwap,
    occupancies,
  ];
}

DocumentSituation? situationOf(
  DocumentType type,
  List<RequirementStatus>? requirements,
) {
  for (final requirement in requirements ?? const <RequirementStatus>[]) {
    if (requirement.type == type) {
      return credentialIssueOf(requirement)?.situation;
    }
  }
  return null;
}
