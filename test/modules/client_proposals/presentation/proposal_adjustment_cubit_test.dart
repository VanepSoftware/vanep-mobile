import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

void main() {
  late MockRequestProposalAdjustment requestAdjustment;

  const price = PriceSuggestion(installmentAmountCents: 29000);

  const priceWithNote = ProposalAdjustmentDraft(
    field: ProposalAdjustmentField.price,
    suggestion: price,
    note: 'Fica melhor assim.',
  );

  setUpAll(() => registerFallbackValue(const ProposalAdjustmentDraft()));

  setUp(() => requestAdjustment = MockRequestProposalAdjustment());

  ProposalAdjustmentCubit buildCubit() => ProposalAdjustmentCubit(
    proposalToken: testVersion2.token,
    requestAdjustment: requestAdjustment,
  );

  test('starts without a subject and cannot be sent', () {
    final cubit = buildCubit();

    expect(cubit.state.draft, const ProposalAdjustmentDraft());
    expect(cubit.state.canSend, isFalse);
  });

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'a subject with its suggestion can be sent',
    build: buildCubit,
    act: (cubit) => cubit
      ..selectField(ProposalAdjustmentField.price)
      ..changeSuggestion(price)
      ..changeNote('Fica melhor assim.'),
    verify: (cubit) {
      expect(cubit.state.draft, priceWithNote);
      expect(cubit.state.canSend, isTrue);
    },
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'erasing the suggestion blocks sending again',
    build: buildCubit,
    seed: () => const ProposalAdjustmentState(draft: priceWithNote),
    act: (cubit) => cubit.changeSuggestion(null),
    verify: (cubit) => expect(cubit.state.canSend, isFalse),
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'sends the adjustment of the open version',
    setUp: () =>
        when(() => requestAdjustment(testVersion2.token, priceWithNote))
            .thenAnswer((_) async => Ok(testVersion2)),
    build: buildCubit,
    seed: () => const ProposalAdjustmentState(draft: priceWithNote),
    act: (cubit) => cubit.send(),
    expect: () => [
      const ProposalAdjustmentState(draft: priceWithNote, isSending: true),
      ProposalAdjustmentState(draft: priceWithNote, sentProposal: testVersion2),
    ],
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'a rule of the back keeps what was written and tells why',
    setUp: () => when(() => requestAdjustment(any(), any())).thenAnswer(
      (_) async =>
          const Err(NegotiationRejectedFailure(detail: 'Ajuste vazio.')),
    ),
    build: buildCubit,
    seed: () => const ProposalAdjustmentState(draft: priceWithNote),
    act: (cubit) => cubit.send(),
    skip: 1,
    expect: () => [
      const ProposalAdjustmentState(
        draft: priceWithNote,
        failure: NegotiationRejectedFailure(detail: 'Ajuste vazio.'),
      ),
    ],
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'cannot send twice nor send an empty adjustment',
    build: buildCubit,
    seed: () =>
        const ProposalAdjustmentState(draft: priceWithNote, isSending: true),
    act: (cubit) => cubit.send(),
    expect: () => <ProposalAdjustmentState>[],
    verify: (_) => verifyNever(() => requestAdjustment(any(), any())),
  );
}
