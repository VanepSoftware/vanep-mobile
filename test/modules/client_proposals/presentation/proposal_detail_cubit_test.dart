import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/usecases/load_proposal_detail.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/failures/contract_readiness_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';
import '../../negotiations/negotiations_mocks.dart';
import '../client_proposals_mocks.dart';

void main() {
  late MockFindClientProposal findProposal;
  late MockFindClientServiceRequest findServiceRequest;
  late MockListClientProposalVersions listVersions;
  late MockAcceptProposal acceptProposal;
  late MockWithdrawServiceRequest withdrawServiceRequest;
  late MockFindContractReadiness findReadiness;
  late Completer<Result<ContractReadinessFailure, ContractReadiness>> readiness;

  final requestToken = testProposalForSiblings.token;
  final accepted = TestProposal(
    token: testVersion2.token,
    version: 2,
    status: ProposalStatus.accepted,
    acceptedAt: DateTime.utc(2026, 10, 25, 13),
  );
  final heldVersion2 = TestProposal(
    token: testVersion2.token,
    version: 2,
    items: testVersion2.items,
    awaitingCredentials: true,
  );

  ProposalDetailState readyState({String? proposalToken}) {
    return ProposalDetailState(
      status: ProposalDetailStatus.ready,
      proposalToken: proposalToken ?? testVersion2.token,
      request: testProposalForSiblings,
      proposal: testVersion2,
      versions: [testVersion1, testVersion2],
    );
  }

  setUpAll(registerNegotiationFallbackValues);

  setUp(() {
    findProposal = MockFindClientProposal();
    findServiceRequest = MockFindClientServiceRequest();
    listVersions = MockListClientProposalVersions();
    acceptProposal = MockAcceptProposal();
    withdrawServiceRequest = MockWithdrawServiceRequest();
    findReadiness = MockFindContractReadiness();
    when(() => findReadiness(any()))
        .thenAnswer((_) async => const Ok(testClientReady));
    when(() => findServiceRequest(requestToken))
        .thenAnswer((_) async => Ok(testProposalForSiblings));
    when(() => findProposal(testVersion2.token))
        .thenAnswer((_) async => Ok(testVersion2));
    when(() => listVersions(requestToken))
        .thenAnswer((_) async => Ok([testVersion1, testVersion2]));
  });

  ProposalDetailCubit buildCubit({String? proposalToken}) {
    return ProposalDetailCubit(
      requestToken: requestToken,
      proposalToken: proposalToken,
      loadProposalDetail: LoadProposalDetail(
        findProposal: findProposal,
        findServiceRequest: findServiceRequest,
        listVersions: listVersions,
        listServiceRequests: MockListClientServiceRequests(),
      ),
      acceptProposal: acceptProposal,
      withdrawServiceRequest: withdrawServiceRequest,
      findContractReadiness: findReadiness,
    );
  }

  group('loading', () {
    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'reads the proposal, the request and the versions',
      build: () => buildCubit(proposalToken: testVersion2.token),
      act: (cubit) => cubit.load(),
      expect: () => [
        ProposalDetailState(
          status: ProposalDetailStatus.loading,
          proposalToken: testVersion2.token,
        ),
        readyState(),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a request without a proposal reads only the request',
      setUp: () =>
          when(() => findServiceRequest(requestToken))
              .thenAnswer((_) async => Ok(testRequestForLucas)),
      build: buildCubit,
      act: (cubit) => cubit.load(),
      expect: () => [
        const ProposalDetailState(status: ProposalDetailStatus.loading),
        ProposalDetailState(
          status: ProposalDetailStatus.ready,
          request: testRequestForLucas,
        ),
      ],
      verify: (_) {
        verifyNever(() => findProposal(any()));
        verifyNever(() => listVersions(any()));
      },
    );

    final declined = TestProposal(
      token: 'proposal-declined',
      status: ProposalStatus.declined,
      declineReason: ProposalDeclineReason.priceTooHigh,
    );
    final closed = TestClientServiceRequest(
      token: requestToken,
      status: ServiceRequestStatus.withdrawn,
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a closed request opens as the last proposal it had',
      setUp: () {
        when(() => findServiceRequest(requestToken))
            .thenAnswer((_) async => Ok(closed));
        when(() => listVersions(requestToken))
            .thenAnswer((_) async => Ok([declined]));
      },
      build: buildCubit,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        ProposalDetailState(
          status: ProposalDetailStatus.ready,
          proposalToken: declined.token,
          request: closed,
          proposal: declined,
          versions: [declined],
        ),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a negotiation that no longer exists leaves the screen',
      setUp: () =>
          when(() => findProposal(testVersion2.token))
              .thenAnswer((_) async => const Err(NegotiationNotFoundFailure())),
      build: () => buildCubit(proposalToken: testVersion2.token),
      act: (cubit) => cubit.load(),
      expect: () => [
        ProposalDetailState(
          status: ProposalDetailStatus.loading,
          proposalToken: testVersion2.token,
        ),
        ProposalDetailState(
          status: ProposalDetailStatus.notFound,
          proposalToken: testVersion2.token,
        ),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a first load without connection offers to try again',
      setUp: () =>
          when(() => listVersions(requestToken))
              .thenAnswer((_) async => const Err(NegotiationNetworkFailure())),
      build: () => buildCubit(proposalToken: testVersion2.token),
      act: (cubit) => cubit.load(),
      expect: () => [
        ProposalDetailState(
          status: ProposalDetailStatus.loading,
          proposalToken: testVersion2.token,
        ),
        ProposalDetailState(
          status: ProposalDetailStatus.loadFailed,
          proposalToken: testVersion2.token,
          loadFailure: const NegotiationNetworkFailure(),
        ),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'opening another version reads it',
      setUp: () =>
          when(() => findProposal(testVersion1.token))
              .thenAnswer((_) async => Ok(testVersion1)),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.showVersion(testVersion1.token),
      expect: () => [
        readyState().copyWith(proposalToken: testVersion1.token),
        readyState(proposalToken: testVersion1.token)
            .copyWith(proposal: testVersion1),
      ],
    );
  });

  group('refreshing by itself', () {
    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'the proposal that arrived takes the place of the wait',
      build: buildCubit,
      seed: () => ProposalDetailState(
        status: ProposalDetailStatus.ready,
        request: testRequestForLucas,
      ),
      act: (cubit) => cubit.refresh(),
      expect: () => [readyState()],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a failure keeps the screen as it is, without a warning',
      setUp: () =>
          when(() => findProposal(testVersion2.token))
              .thenAnswer((_) async => const Err(NegotiationNetworkFailure())),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.refresh(),
      expect: () => const <ProposalDetailState>[],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'does nothing while an acceptance is under way',
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: () => readyState().copyWith(isAccepting: true),
      act: (cubit) => cubit.refresh(),
      expect: () => const <ProposalDetailState>[],
      verify: (_) => verifyNever(() => findProposal(any())),
    );

    test('a cancellation finished meanwhile is not undone', () async {
      final answer = Completer<Result<NegotiationFailure, Proposal>>();
      when(() => findProposal(testVersion2.token))
          .thenAnswer((_) => answer.future);
      final cubit = buildCubit(proposalToken: testVersion2.token)
        ..emit(readyState());
      addTearDown(cubit.close);
      final closed = TestClientServiceRequest(
        status: ServiceRequestStatus.withdrawn,
      );
      when(() => withdrawServiceRequest(any())).thenAnswer((_) async => Ok(closed));

      final refreshing = cubit.refresh();
      await cubit.cancelRequest();
      answer.complete(Ok(testVersion2));
      await refreshing;

      expect(cubit.state.request, closed);
    });

    test('an acceptance started meanwhile is not undone', () async {
      final answer = Completer<Result<NegotiationFailure, Proposal>>();
      when(() => findProposal(testVersion2.token))
          .thenAnswer((_) => answer.future);
      final cubit = buildCubit(proposalToken: testVersion2.token)
        ..emit(readyState());
      addTearDown(cubit.close);

      final refreshing = cubit.refresh();
      final accepting = readyState().copyWith(isAccepting: true);
      cubit.emit(accepting);
      answer.complete(Ok(testVersion2));
      await refreshing;

      expect(cubit.state, accepting);
    });
  });

  group('asking to accept', () {
    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'checks the readiness and opens the consent',
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.requestAccept(),
      expect: () => [
        readyState().copyWith(isCheckingAcceptance: true),
        readyState().copyWith(acceptPrompt: const AcceptConsentPrompt()),
      ],
      verify: (_) =>
          verify(() => findReadiness([testAna.token, testPedro.token]))
              .called(1),
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a client without an address goes straight to the address sheet',
      setUp: () =>
          when(() => findReadiness(any()))
              .thenAnswer((_) async => const Ok(testClientWithoutAddress)),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.requestAccept(),
      skip: 1,
      expect: () => [
        readyState().copyWith(
          acceptPrompt: const AcceptRejectionPrompt(
            AcceptRejection.clientAddressRequired,
          ),
        ),
      ],
      verify: (_) => verifyNever(
        () => acceptProposal(any(), consent: any(named: 'consent')),
      ),
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'an unavailable readiness lets the back decide',
      setUp: () => when(() => findReadiness(any()))
          .thenAnswer((_) async => const Err(ContractReadinessFailure.network)),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.requestAccept(),
      skip: 1,
      expect: () => [
        readyState().copyWith(acceptPrompt: const AcceptConsentPrompt()),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a reload during the readiness check opens no sheet',
      setUp: () {
        readiness = Completer();
        when(() => findReadiness(any())).thenAnswer((_) => readiness.future);
      },
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) async {
        final asking = cubit.requestAccept();
        await cubit.load();
        readiness.complete(const Ok(testClientReady));
        await asking;
      },
      expect: () => [
        readyState().copyWith(isCheckingAcceptance: true),
        readyState(),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'opening another version during the readiness check opens no sheet',
      setUp: () {
        readiness = Completer();
        when(() => findReadiness(any())).thenAnswer((_) => readiness.future);
        when(() => findProposal(testVersion1.token))
            .thenAnswer((_) async => Ok(testVersion1));
      },
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) async {
        final asking = cubit.requestAccept();
        await cubit.showVersion(testVersion1.token);
        readiness.complete(const Ok(testClientReady));
        await asking;
      },
      skip: 1,
      expect: () => [
        readyState().copyWith(proposalToken: testVersion1.token),
        readyState(proposalToken: testVersion1.token)
            .copyWith(proposal: testVersion1),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a version held by the driver documents cannot be accepted',
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: () => readyState().copyWith(proposal: heldVersion2),
      act: (cubit) => cubit.requestAccept(),
      expect: () => <ProposalDetailState>[],
      verify: (_) => verifyNever(() => findReadiness(any())),
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a version that is not open cannot be accepted',
      build: () => buildCubit(proposalToken: testVersion1.token),
      seed: () =>
          readyState(proposalToken: testVersion1.token)
              .copyWith(proposal: testVersion1),
      act: (cubit) => cubit.requestAccept(),
      expect: () => <ProposalDetailState>[],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'from the chat, loads the version and opens the consent without accepting',
      build: () => buildCubit(proposalToken: testVersion2.token),
      act: (cubit) => cubit.loadAndRequestAccept(),
      expect: () => [
        ProposalDetailState(
          status: ProposalDetailStatus.loading,
          proposalToken: testVersion2.token,
        ),
        readyState(),
        readyState().copyWith(isCheckingAcceptance: true),
        readyState().copyWith(acceptPrompt: const AcceptConsentPrompt()),
      ],
      verify: (_) => verifyNever(
        () => acceptProposal(any(), consent: any(named: 'consent')),
      ),
    );
  });

  group('accepting with the consent', () {
    void answerAccept(Object result) {
      when(
        () => acceptProposal(
          testVersion2.token,
          consent: const ChildDataConsent.granted(),
        ),
      ).thenAnswer(
        (_) async => switch (result) {
          final NegotiationFailure failure => Err(failure),
          _ => Ok(result as Proposal),
        },
      );
    }

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'accepts the open version',
      setUp: () => answerAccept(accepted),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.accept(const ChildDataConsent.granted()),
      expect: () => [
        readyState().copyWith(isAccepting: true),
        readyState().copyWith(proposal: accepted, acceptedProposal: accepted),
      ],
    );

    for (final (code, rejection, failure) in [
      (
        'proposal.accept.slot_taken',
        AcceptRejection.slotTaken,
        const NegotiationConflictFailure(
          detail: 'Já contratado.',
          code: 'proposal.accept.slot_taken',
        ),
      ),
      (
        'proposal.accept.stale',
        AcceptRejection.stale,
        const NegotiationConflictFailure(
          detail: 'Mudou.',
          code: 'proposal.accept.stale',
        ),
      ),
      (
        'proposal.expired',
        AcceptRejection.expired,
        const NegotiationConflictFailure(
          detail: 'Venceu.',
          code: 'proposal.expired',
        ),
      ),
      (
        'proposal.accept.client_address_required',
        AcceptRejection.clientAddressRequired,
        const NegotiationRejectedFailure(
          detail: 'Sem endereço.',
          code: 'proposal.accept.client_address_required',
        ),
      ),
      (
        'proposal.accept.driver_pending',
        AcceptRejection.driverPending,
        const NegotiationConflictFailure(
          detail: 'Regularizando.',
          code: 'proposal.accept.driver_pending',
        ),
      ),
    ]) {
      blocTest<ProposalDetailCubit, ProposalDetailState>(
        '$code opens its own sheet',
        setUp: () => answerAccept(failure),
        build: () => buildCubit(proposalToken: testVersion2.token),
        seed: readyState,
        act: (cubit) => cubit.accept(const ChildDataConsent.granted()),
        expect: () => [
          readyState().copyWith(isAccepting: true),
          readyState().copyWith(acceptPrompt: AcceptRejectionPrompt(rejection)),
        ],
      );
    }

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a consent the back did not get opens the consent again',
      setUp: () => answerAccept(
        const NegotiationInvalidFailure(
          code: 'proposal.accept.consent_required',
        ),
      ),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.accept(const ChildDataConsent.granted()),
      expect: () => [
        readyState().copyWith(isAccepting: true),
        readyState().copyWith(acceptPrompt: const AcceptConsentPrompt()),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'an unknown conflict shows the detail of the back and reloads',
      setUp: () => answerAccept(
        const NegotiationConflictFailure(detail: 'A versão 3 chegou.'),
      ),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.accept(const ChildDataConsent.granted()),
      expect: () => [
        readyState().copyWith(isAccepting: true),
        readyState().copyWith(
          actionFailure: const NegotiationConflictFailure(
            detail: 'A versão 3 chegou.',
          ),
        ),
        readyState(),
      ],
      verify: (_) => verify(() => findProposal(testVersion2.token)).called(1),
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a proposal that no longer exists leaves the screen',
      setUp: () => answerAccept(const NegotiationNotFoundFailure()),
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: readyState,
      act: (cubit) => cubit.accept(const ChildDataConsent.granted()),
      skip: 1,
      expect: () => [
        readyState().copyWith(status: ProposalDetailStatus.notFound),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a version held by the driver documents is not sent',
      build: () => buildCubit(proposalToken: testVersion2.token),
      seed: () => readyState().copyWith(proposal: heldVersion2),
      act: (cubit) => cubit.accept(const ChildDataConsent.granted()),
      expect: () => <ProposalDetailState>[],
      verify: (_) => verifyNever(
        () => acceptProposal(any(), consent: any(named: 'consent')),
      ),
    );
  });

  test('the state can accept only an open version not held', () {
    expect(readyState().canAccept, isTrue);
    expect(readyState().copyWith(proposal: heldVersion2).canAccept, isFalse);
    expect(readyState().copyWith(proposal: testVersion1).canAccept, isFalse);
  });

  group('cancelling the request', () {
    final requestState = ProposalDetailState(
      status: ProposalDetailStatus.ready,
      request: testRequestForLucas,
    );
    final withdrawn = TestClientServiceRequest(
      token: testRequestForLucas.token,
      status: ServiceRequestStatus.withdrawn,
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'shows the request as cancelled',
      setUp: () =>
          when(() => withdrawServiceRequest(requestToken))
              .thenAnswer((_) async => Ok(withdrawn)),
      build: buildCubit,
      seed: () => requestState,
      act: (cubit) => cubit.cancelRequest(),
      expect: () => [
        requestState.copyWith(isCancelling: true),
        requestState.copyWith(request: withdrawn),
      ],
    );

    blocTest<ProposalDetailCubit, ProposalDetailState>(
      'a request answered meanwhile shows why and reloads',
      setUp: () {
        when(() => withdrawServiceRequest(requestToken)).thenAnswer(
          (_) async =>
              const Err(NegotiationConflictFailure(detail: 'Já respondido.')),
        );
        when(() => findServiceRequest(requestToken))
            .thenAnswer((_) async => Ok(testRequestForLucas));
      },
      build: buildCubit,
      seed: () => requestState,
      act: (cubit) => cubit.cancelRequest(),
      skip: 1,
      expect: () => [
        requestState.copyWith(
          actionFailure: const NegotiationConflictFailure(
            detail: 'Já respondido.',
          ),
        ),
        requestState,
      ],
    );
  });
}
