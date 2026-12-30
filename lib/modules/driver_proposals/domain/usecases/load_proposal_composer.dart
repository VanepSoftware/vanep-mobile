import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_my_personal_address.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

NegotiationFailure negotiationFailureFromVans(DriverVanFailure failure) {
  return failure == DriverVanFailure.network
      ? const NegotiationNetworkFailure()
      : const NegotiationUnexpectedFailure();
}

class LoadProposalComposer {
  const LoadProposalComposer({
    required this.findServiceRequest,
    required this.findProposal,
    required this.listMyVans,
    required this.loadMyCompliance,
    required this.findMyPersonalAddress,
    required this.loadVanSeats,
    required this.draftRepository,
  });

  final FindDriverServiceRequest findServiceRequest;

  final FindDriverProposal findProposal;

  final ListMyVans listMyVans;

  final LoadMyCompliance loadMyCompliance;

  final FindMyPersonalAddress findMyPersonalAddress;

  final LoadVanSeats loadVanSeats;

  final ProposalDraftRepository draftRepository;

  Future<Result<NegotiationFailure, ProposalComposerSetup>> call(
    ProposalComposerArguments arguments,
  ) async {
    final (
      requestResult,
      proposalResult,
      vansResult,
      complianceResult,
      addressResult,
    ) = await (
      findServiceRequest(arguments.requestToken),
      findPreviousVersion(arguments.previousProposalToken),
      listMyVans(),
      loadMyCompliance(),
      findMyPersonalAddress(),
    ).wait;
    final vansFailure = vansResult.errorOrNull;
    final failure =
        requestResult.errorOrNull ??
        proposalResult.errorOrNull ??
        (vansFailure == null ? null : negotiationFailureFromVans(vansFailure));
    if (failure != null) return Err(failure);
    final request = requestResult.valueOrNull!;
    final previousVersion = proposalResult.valueOrNull;
    final vans = vansResult.valueOrNull!;
    final conditions = previousVersion == null
        ? await findDefaultConditionsOf(vans)
        : null;
    final draft = await buildDraft(
      arguments,
      request: request,
      previousVersion: previousVersion,
      conditions: conditions,
      vans: vans,
    );
    return Ok(
      ProposalComposerSetup(
        request: request,
        previousVersion: previousVersion,
        vans: vans,
        draft: draft,
        compliance: complianceResult.valueOrNull,
        personalAddress: personalAddressStatusOf(addressResult),
        seatsByVan: await loadVanSeats(
          vans,
          request,
          day: draft.startsOn ?? request.desiredStartDate,
        ),
        hasDefaultConditions: conditions == ProposalConditions.ofDraft(draft),
      ).withOfferableVehicle(),
    );
  }

  Future<ProposalDraft> buildDraft(
    ProposalComposerArguments arguments, {
    required DriverServiceRequest request,
    required Proposal? previousVersion,
    required ProposalConditions? conditions,
    required List<DriverVan> vans,
  }) async {
    if (previousVersion != null && arguments.appliesAdjustments) {
      return applyPendingAdjustments(previousVersion, request);
    }
    final saved = await draftRepository.findDraft(
      request,
      previousProposalToken: previousVersion?.token,
    );
    final draft = saved ?? startDraft(request, previousVersion, conditions);
    final chosenVan = arguments.vehicleToken;
    if (chosenVan != null) return draft.withVehicle(chosenVan);
    final hasVan = vans.any((van) => van.token == draft.vehicleToken);
    return hasVan ? draft : draft.withVehicle(arguments.suggestedVehicleToken);
  }

  ProposalDraft startDraft(
    DriverServiceRequest request,
    Proposal? previousVersion,
    ProposalConditions? conditions,
  ) {
    if (previousVersion != null) {
      return ProposalDraft.fromProposal(previousVersion, request);
    }
    final draft = ProposalDraft.fromRequest(request)
        .withInstallments(proposalMaxInstallments);
    return conditions == null ? draft : conditions.applyTo(draft);
  }

  // The device may have been used by another driver, whose van is not in the
  // list.
  Future<ProposalConditions?> findDefaultConditionsOf(
    List<DriverVan> vans,
  ) async {
    final conditions = await draftRepository.findDefaultConditions();
    final isOwn = vans.any((van) => van.token == conditions?.vehicleToken);
    return isOwn ? conditions : null;
  }

  Future<Result<NegotiationFailure, Proposal?>> findPreviousVersion(
    String? proposalToken,
  ) async {
    if (proposalToken == null) return const Ok(null);
    return findProposal(proposalToken);
  }
}

PersonalAddressStatus personalAddressStatusOf(
  Result<PersonalAddressFailure, PersonalAddress?> result,
) {
  return switch (result) {
    Ok(value: null) => PersonalAddressStatus.missing,
    Ok() => PersonalAddressStatus.present,
    Err() => PersonalAddressStatus.unknown,
  };
}
