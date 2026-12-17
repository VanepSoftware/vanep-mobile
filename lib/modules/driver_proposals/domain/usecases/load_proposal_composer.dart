import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_my_personal_address.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_request_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_service_request.dart';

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
    required this.findDriverOccupancy,
  });

  final FindDriverServiceRequest findServiceRequest;

  final FindDriverProposal findProposal;

  final ListMyVans listMyVans;

  final LoadMyCompliance loadMyCompliance;

  final FindMyPersonalAddress findMyPersonalAddress;

  final FindDriverOccupancy findDriverOccupancy;

  Future<Result<NegotiationFailure, ProposalComposerSetup>> call(
    String requestToken, {
    String? previousProposalToken,
  }) async {
    final (
      requestResult,
      proposalResult,
      vansResult,
      complianceResult,
      addressResult,
    ) = await (
      findServiceRequest(requestToken),
      findPreviousVersion(previousProposalToken),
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
    final vans = vansResult.valueOrNull!;
    final setup = ProposalComposerSetup.from(
      request: request,
      vans: vans,
      previousVersion: proposalResult.valueOrNull,
      compliance: complianceResult.valueOrNull,
      personalAddress: personalAddressStatusOf(addressResult),
    );
    final day = setup.draft.startsOn ?? seatsDayOf(request);
    return Ok(setup.withOccupancies(await findOccupanciesOf(vans, day)));
  }

  Future<Map<String, DriverOccupancy>> findOccupanciesOf(
    List<DriverVan> vans,
    DateTime day,
  ) async {
    if (vans.length == 1) {
      final result = await findDriverOccupancy(day: day);
      return {vans.single.token: ?result.valueOrNull};
    }
    final results = await Future.wait([
      for (final van in vans) findDriverOccupancy.ofVan(van.token, day: day),
    ]);
    return {
      for (var index = 0; index < vans.length; index++)
        vans[index].token: ?results[index].valueOrNull,
    };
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
