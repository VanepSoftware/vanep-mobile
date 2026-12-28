import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/negotiations/data/datasources/negotiation_payloads.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/negotiation_request_body.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/proposal_dto.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/service_request_dto.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

class DriverNegotiationRemoteDataSource {
  const DriverNegotiationRemoteDataSource({
    required this.dio,
    required this.environment,
  });

  final Dio dio;
  final Environment environment;

  String get requestsEndpoint => environment.driverServiceRequestsEndpoint;

  String get proposalsEndpoint => environment.driverProposalsEndpoint;

  Future<NegotiationPage<DriverServiceRequest>> listMyServiceRequests({
    required Set<ServiceRequestStatus> statuses,
    String? conversationToken,
    int page = 0,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      requestsEndpoint,
      queryParameters: listQuery(
        statuses: statuses,
        conversationToken: conversationToken,
        page: page,
      ),
    );
    return readPage(response.data, DriverServiceRequestDto.fromJson);
  }

  Future<DriverServiceRequest> findServiceRequest(String token) async {
    final response = await dio.get<Map<String, dynamic>>(
      negotiationPath(requestsEndpoint, token),
    );
    return readOne(response.data, DriverServiceRequestDto.fromJson);
  }

  Future<void> openServiceRequest(String token) async {
    await dio.post<void>(negotiationPath(requestsEndpoint, token, 'open'));
  }

  Future<DriverServiceRequest> declineServiceRequest(
    String token,
    RequestDeclineReason reason, {
    String note = '',
  }) async {
    final response = await dio.post<Map<String, dynamic>>(
      negotiationPath(requestsEndpoint, token, 'decline'),
      data: requestDeclineToJson(reason, note),
    );
    return readOne(response.data, DriverServiceRequestDto.fromJson);
  }

  Future<Proposal> sendProposal(ProposalDraft draft) async {
    final response = await dio.post<Map<String, dynamic>>(
      negotiationPath(requestsEndpoint, draft.serviceRequestToken, 'proposals'),
      data: proposalDraftToJson(draft),
    );
    return readOne(response.data, ProposalDto.fromJson);
  }

  Future<List<Proposal>> listProposalVersions(
    String serviceRequestToken,
  ) async {
    final response = await dio.get<List<dynamic>>(
      negotiationPath(requestsEndpoint, serviceRequestToken, 'proposals'),
    );
    return readProposalVersions(response.data);
  }

  Future<Proposal> findProposal(String token) async {
    final response = await dio.get<Map<String, dynamic>>(
      negotiationPath(proposalsEndpoint, token),
    );
    return readOne(response.data, ProposalDto.fromJson);
  }

  Future<Proposal> withdrawProposal(String token) async {
    final response = await dio.post<Map<String, dynamic>>(
      negotiationPath(proposalsEndpoint, token, 'withdraw'),
    );
    return readOne(response.data, ProposalDto.fromJson);
  }

  Future<Proposal> keepProposal(String token) async {
    final response = await dio.post<Map<String, dynamic>>(
      negotiationPath(proposalsEndpoint, token, 'keep'),
    );
    return readOne(response.data, ProposalDto.fromJson);
  }
}
