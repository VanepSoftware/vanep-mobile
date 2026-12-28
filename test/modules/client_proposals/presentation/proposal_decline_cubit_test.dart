import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

void main() {
  late MockDeclineProposal declineProposal;

  const chosen = ProposalDeclineState(
    reason: ProposalDeclineReason.choseAnotherDriver,
    note: 'Obrigada, Carlos.',
  );

  setUpAll(() => registerFallbackValue(ProposalDeclineReason.other));

  setUp(() => declineProposal = MockDeclineProposal());

  ProposalDeclineCubit buildCubit() => ProposalDeclineCubit(
    proposalToken: testVersion2.token,
    declineProposal: declineProposal,
  );

  test('offers five reasons and needs one to decline', () {
    expect(ProposalDeclineReason.values, hasLength(5));
    expect(buildCubit().state.canSend, isFalse);
  });

  blocTest<ProposalDeclineCubit, ProposalDeclineState>(
    'a reason is enough, the message is optional',
    build: buildCubit,
    act: (cubit) => cubit.selectReason(ProposalDeclineReason.priceTooHigh),
    verify: (cubit) => expect(cubit.state.canSend, isTrue),
  );

  blocTest<ProposalDeclineCubit, ProposalDeclineState>(
    'keeps the message written',
    build: buildCubit,
    act: (cubit) => cubit
      ..selectReason(ProposalDeclineReason.choseAnotherDriver)
      ..changeNote('Obrigada, Carlos.'),
    expect: () => [
      const ProposalDeclineState(
        reason: ProposalDeclineReason.choseAnotherDriver,
      ),
      chosen,
    ],
  );

  blocTest<ProposalDeclineCubit, ProposalDeclineState>(
    'sends the reason and the message together',
    setUp: () => when(
      () => declineProposal(
        testVersion2.token,
        ProposalDeclineReason.choseAnotherDriver,
        note: 'Obrigada, Carlos.',
      ),
    ).thenAnswer((_) async => Ok(testVersion2)),
    build: buildCubit,
    seed: () => chosen,
    act: (cubit) => cubit.send(),
    expect: () => [
      chosen.copyWith(isSending: true),
      chosen.copyWith(declinedProposal: testVersion2),
    ],
  );

  blocTest<ProposalDeclineCubit, ProposalDeclineState>(
    'a failure keeps what was chosen and tells why',
    setUp: () =>
        when(() => declineProposal(any(), any(), note: any(named: 'note')))
            .thenAnswer((_) async => const Err(NegotiationNetworkFailure())),
    build: buildCubit,
    seed: () => chosen,
    act: (cubit) => cubit.send(),
    skip: 1,
    expect: () => [chosen.copyWith(failure: const NegotiationNetworkFailure())],
  );

  test('a change made while sending does not allow a second send', () async {
    final answer = Completer<Result<NegotiationFailure, Proposal>>();
    when(() => declineProposal(any(), any(), note: any(named: 'note')))
        .thenAnswer((_) => answer.future);
    final cubit = buildCubit()
      ..selectReason(ProposalDeclineReason.priceTooHigh);

    final sending = cubit.send();
    cubit
      ..selectReason(ProposalDeclineReason.other)
      ..changeNote('Obrigada.');

    expect(cubit.state.isSending, isTrue);
    await cubit.send();
    verify(() => declineProposal(any(), any(), note: any(named: 'note')))
        .called(1);

    answer.complete(Ok(testVersion2));
    await sending;
    expect(cubit.state.isSending, isFalse);
  });

  blocTest<ProposalDeclineCubit, ProposalDeclineState>(
    'without a reason nothing is sent',
    build: buildCubit,
    act: (cubit) => cubit.send(),
    expect: () => <ProposalDeclineState>[],
    verify: (_) => verifyNever(
      () => declineProposal(any(), any(), note: any(named: 'note')),
    ),
  );

  blocTest<ProposalDeclineCubit, ProposalDeclineState>(
    'a message over the limit is not sent',
    build: buildCubit,
    seed: () => chosen.copyWith(note: 'a' * 501),
    act: (cubit) => cubit.send(),
    expect: () => <ProposalDeclineState>[],
    verify: (_) => verifyNever(
      () => declineProposal(any(), any(), note: any(named: 'note')),
    ),
  );
}
