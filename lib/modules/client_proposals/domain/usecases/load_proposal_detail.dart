import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_detail.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_client_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_client_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_proposal_versions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

class LoadProposalDetail {
  const LoadProposalDetail({
    required this.findProposal,
    required this.findServiceRequest,
    required this.listVersions,
    required this.listServiceRequests,
    this.clock = DateTime.now,
  });

  final FindClientProposal findProposal;

  final FindClientServiceRequest findServiceRequest;

  final ListClientProposalVersions listVersions;

  final ListClientServiceRequests listServiceRequests;

  final DateTime Function() clock;

  Future<Result<NegotiationFailure, ProposalDetail>> call(
    String requestToken, {
    String? proposalToken,
  }) async {
    if (proposalToken == null) return loadRequest(requestToken);
    final (proposalResult, requestResult, versionsResult) = await (
      findProposal(proposalToken),
      findServiceRequest(requestToken),
      listVersions(requestToken),
    ).wait;
    final failure =
        proposalResult.errorOrNull ??
        requestResult.errorOrNull ??
        versionsResult.errorOrNull;
    if (failure != null) return Err(failure);
    return withOtherProposals(
      ProposalDetail(
        request: requestResult.valueOrNull!,
        proposal: proposalResult.valueOrNull,
        versions: versionsResult.valueOrNull!,
      ),
    );
  }

  // A closed request does not name its proposal, so the last version tells how
  // the negotiation ended.
  Future<Result<NegotiationFailure, ProposalDetail>> loadRequest(
    String requestToken,
  ) async {
    final requestResult = await findServiceRequest(requestToken);
    if (requestResult case Err(:final error)) return Err(error);
    final request = requestResult.valueOrNull!;
    // The proposal may have arrived while the family waited on the request.
    final currentProposal = request.currentProposal;
    if (currentProposal != null) {
      return call(requestToken, proposalToken: currentProposal.token);
    }
    if (!closedServiceRequestStatuses.contains(request.status)) {
      return Ok(ProposalDetail(request: request));
    }
    final versionsResult = await listVersions(requestToken);
    if (versionsResult case Err(:final error)) return Err(error);
    final versions = [...versionsResult.valueOrNull!]
      ..sort((first, second) => first.version.compareTo(second.version));
    return withOtherProposals(
      ProposalDetail(
        request: request,
        proposal: versions.lastOrNull,
        versions: versions,
      ),
    );
  }

  // A list that cannot be read does not take the page down.
  Future<Result<NegotiationFailure, ProposalDetail>> withOtherProposals(
    ProposalDetail detail,
  ) async {
    final stage = negotiationStageOf(
      detail.request,
      detail.proposal,
      now: clock(),
    );
    if (!stage.offersOtherProposals) return Ok(detail);
    final result = await listServiceRequests(
      statuses: const {ServiceRequestStatus.answered},
    );
    return Ok(
      ProposalDetail(
        request: detail.request,
        proposal: detail.proposal,
        versions: detail.versions,
        otherProposals: [
          for (final request in result.valueOrNull?.items ?? const [])
            if (clientTurnOf(request) == ClientTurn.proposalReceived) request,
        ],
      ),
    );
  }
}
