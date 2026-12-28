import 'package:vanep_mobile/core/result/result.dart';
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
  });

  final FindClientProposal findProposal;

  final FindClientServiceRequest findServiceRequest;

  final ListClientProposalVersions listVersions;

  final ListClientServiceRequests listServiceRequests;

  Future<Result<NegotiationFailure, ProposalDetail>> call(
    String requestToken, {
    String? proposalToken,
  }) async {
    if (proposalToken == null) {
      final result = await findServiceRequest(requestToken);
      return result.fold(
        Err.new,
        (request) => withOtherProposals(ProposalDetail(request: request)),
      );
    }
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

  // A list that cannot be read does not take the page down.
  Future<Result<NegotiationFailure, ProposalDetail>> withOtherProposals(
    ProposalDetail detail,
  ) async {
    if (!detail.stage.offersOtherProposals) return Ok(detail);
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
