import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/usecases/load_proposal_detail.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_detail.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

void main() {
  late MockFindClientProposal findProposal;
  late MockFindClientServiceRequest findServiceRequest;
  late MockListClientProposalVersions listVersions;
  late MockListClientServiceRequests listServiceRequests;
  late LoadProposalDetail loadProposalDetail;

  final requestToken = testProposalForSiblings.token;

  setUp(() {
    findProposal = MockFindClientProposal();
    findServiceRequest = MockFindClientServiceRequest();
    listVersions = MockListClientProposalVersions();
    listServiceRequests = MockListClientServiceRequests();
    loadProposalDetail = LoadProposalDetail(
      findProposal: findProposal,
      findServiceRequest: findServiceRequest,
      listVersions: listVersions,
      listServiceRequests: listServiceRequests,
      clock: () => testProposalsNow,
    );
    when(() => findServiceRequest(requestToken))
        .thenAnswer((_) async => Ok(testProposalForSiblings));
    when(() => findProposal(testVersion2.token))
        .thenAnswer((_) async => Ok(testVersion2));
    when(() => listVersions(requestToken))
        .thenAnswer((_) async => Ok([testVersion1, testVersion2]));
  });

  test('reads the proposal, the request and the versions', () async {
    final result = await loadProposalDetail(
      requestToken,
      proposalToken: testVersion2.token,
    );

    expect(
      result.valueOrNull,
      ProposalDetail(
        request: testProposalForSiblings,
        proposal: testVersion2,
        versions: [testVersion1, testVersion2],
      ),
    );
  });

  test('the proposal that arrived is read with the request', () async {
    final result = await loadProposalDetail(requestToken);

    expect(result.valueOrNull?.proposal, testVersion2);
  });

  test('a request without a proposal reads only the request', () async {
    when(() => findServiceRequest(requestToken))
        .thenAnswer((_) async => Ok(testRequestForLucas));

    final result = await loadProposalDetail(requestToken);

    expect(result.valueOrNull, ProposalDetail(request: testRequestForLucas));
    verifyNever(() => findProposal(any()));
    verifyNever(() => listVersions(any()));
    verifyNever(() => listServiceRequests(statuses: any(named: 'statuses')));
  });

  group('a request the driver declined', () {
    final declined = TestClientServiceRequest(
      token: 'request-declined',
      status: ServiceRequestStatus.declined,
    );

    setUp(() {
      when(() => findServiceRequest(declined.token))
          .thenAnswer((_) async => Ok(declined));
      when(() => listVersions(declined.token))
          .thenAnswer((_) async => const Ok([]));
    });

    test('brings the proposals still waiting for the family', () async {
      when(
        () => listServiceRequests(
          statuses: const {ServiceRequestStatus.answered},
        ),
      ).thenAnswer(
        (_) async => Ok(
          NegotiationPage(
            items: [testProposalForSiblings, testAdjustmentForPedro],
            totalElements: 2,
            isLast: true,
          ),
        ),
      );

      final result = await loadProposalDetail(declined.token);

      expect(result.valueOrNull?.otherProposals, [testProposalForSiblings]);
    });

    test('opens even when the other proposals cannot be read', () async {
      when(
        () => listServiceRequests(
          statuses: const {ServiceRequestStatus.answered},
        ),
      ).thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      final result = await loadProposalDetail(declined.token);

      expect(result.valueOrNull, ProposalDetail(request: declined));
    });
  });

  group('a closed request opened without a proposal', () {
    final closed = TestClientServiceRequest(
      token: 'request-closed',
      status: ServiceRequestStatus.withdrawn,
    );

    setUp(() {
      when(() => findServiceRequest(closed.token))
          .thenAnswer((_) async => Ok(closed));
    });

    test('shows the last proposal it had', () async {
      when(() => listVersions(closed.token))
          .thenAnswer((_) async => Ok([testVersion2, testVersion1]));

      final result = await loadProposalDetail(closed.token);

      expect(
        result.valueOrNull,
        ProposalDetail(
          request: closed,
          proposal: testVersion2,
          versions: [testVersion1, testVersion2],
        ),
      );
      verifyNever(() => findProposal(any()));
    });

    test('that never had one brings only the request', () async {
      when(() => listVersions(closed.token))
          .thenAnswer((_) async => const Ok([]));

      final result = await loadProposalDetail(closed.token);

      expect(result.valueOrNull, ProposalDetail(request: closed));
    });

    test('fails when the versions cannot be read', () async {
      when(() => listVersions(closed.token))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      final result = await loadProposalDetail(closed.token);

      expect(result.errorOrNull, const NegotiationNetworkFailure());
    });
  });

  test('any of the three failing fails the detail', () async {
    when(() => listVersions(requestToken))
        .thenAnswer((_) async => const Err(NegotiationNotFoundFailure()));

    final result = await loadProposalDetail(
      requestToken,
      proposalToken: testVersion2.token,
    );

    expect(result.errorOrNull, const NegotiationNotFoundFailure());
  });
}
