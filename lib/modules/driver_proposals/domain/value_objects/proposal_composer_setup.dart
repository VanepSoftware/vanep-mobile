import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/requirement_status.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/vehicle_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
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

class ProposalComposerSetup extends Equatable {
  const ProposalComposerSetup({
    required this.request,
    required this.vans,
    required this.draft,
    this.compliance,
    this.personalAddress = PersonalAddressStatus.unknown,
  });

  factory ProposalComposerSetup.from({
    required DriverServiceRequest request,
    required List<DriverVan> vans,
    Proposal? previousVersion,
    DriverCompliance? compliance,
    PersonalAddressStatus personalAddress = PersonalAddressStatus.unknown,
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
    ).withOfferableVehicle();
  }

  final DriverServiceRequest request;

  final List<DriverVan> vans;

  final ProposalDraft draft;

  final DriverCompliance? compliance;

  final PersonalAddressStatus personalAddress;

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

  bool canOffer(DriverVan van) => eligibilityOf(van) is! OfferBlocked;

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

  ProposalComposerSetup withOfferableVehicle() {
    return withDraft(
      draft.withVehicle(
        resolveProposalVehicle(draft.vehicleToken, offerableVans),
      ),
    );
  }

  ProposalComposerSetup copyWith({
    List<DriverVan>? vans,
    ProposalDraft? draft,
    DriverCompliance? compliance,
    PersonalAddressStatus? personalAddress,
  }) {
    return ProposalComposerSetup(
      request: request,
      vans: vans ?? this.vans,
      draft: draft ?? this.draft,
      compliance: compliance ?? this.compliance,
      personalAddress: personalAddress ?? this.personalAddress,
    );
  }

  @override
  List<Object?> get props => [
    request,
    vans,
    draft,
    compliance,
    personalAddress,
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
