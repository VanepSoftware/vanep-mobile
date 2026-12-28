import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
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

  final emptyForm = ProposalAdjustmentForm.of(
    testVersion2,
    testProposalForSiblings,
  );
  final priceForm = emptyForm.copyWith(
    field: ProposalAdjustmentField.price,
    installmentAmountCents: () => 29000,
    note: 'Fica melhor assim.',
  );
  final ready = ProposalAdjustmentState(
    form: priceForm,
    today: testProposalsNow,
  );
  const priceDraft = ProposalAdjustmentDraft(
    field: ProposalAdjustmentField.price,
    suggestion: PriceSuggestion(installmentAmountCents: 29000),
    note: 'Fica melhor assim.',
  );

  setUpAll(() => registerFallbackValue(const ProposalAdjustmentDraft()));

  setUp(() => requestAdjustment = MockRequestProposalAdjustment());

  ProposalAdjustmentCubit buildCubit() => ProposalAdjustmentCubit(
    form: emptyForm,
    requestAdjustment: requestAdjustment,
    clock: () => testProposalsNow,
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'starts without a subject and can be sent once it is filled in',
    build: buildCubit,
    act: (cubit) {
      expect(cubit.state.canSend, isFalse);
      cubit.changeForm(priceForm);
    },
    expect: () => [ready],
    verify: (cubit) => expect(cubit.state.canSend, isTrue),
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'sends the adjustment of the open version',
    setUp: () =>
        when(() => requestAdjustment(testVersion2.token, priceDraft))
            .thenAnswer((_) async => Ok(testVersion2)),
    build: buildCubit,
    seed: () => ready,
    act: (cubit) => cubit.send(),
    expect: () => [
      ready.copyWith(isSending: true),
      ready.copyWith(sentProposal: testVersion2),
    ],
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'a rule of the back keeps what was written and tells why',
    setUp: () => when(() => requestAdjustment(any(), any())).thenAnswer(
      (_) async =>
          const Err(NegotiationRejectedFailure(detail: 'Ajuste vazio.')),
    ),
    build: buildCubit,
    seed: () => ready,
    act: (cubit) => cubit.send(),
    skip: 1,
    expect: () => [
      ready.copyWith(
        failure: const NegotiationRejectedFailure(detail: 'Ajuste vazio.'),
      ),
    ],
  );

  blocTest<ProposalAdjustmentCubit, ProposalAdjustmentState>(
    'does not send twice',
    build: buildCubit,
    seed: () => ready.copyWith(isSending: true),
    act: (cubit) => cubit.send(),
    expect: () => <ProposalAdjustmentState>[],
    verify: (_) => verifyNever(() => requestAdjustment(any(), any())),
  );
}
