import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import '../../conversations/conversations_mocks.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

void main() {
  late MockKeepProposal keepProposal;
  late MockSendConversationMessage sendMessage;

  setUp(() {
    keepProposal = MockKeepProposal();
    sendMessage = MockSendConversationMessage();
  });

  KeepProposalCubit build() => KeepProposalCubit(
    proposalToken: 'proposal-v1',
    conversationToken: 'conversation-1',
    keepProposal: keepProposal,
    sendMessage: sendMessage,
  );

  test('two taps keep only once', () async {
    final answer = Completer<Result<NegotiationFailure, Proposal>>();
    when(() => keepProposal('proposal-v1')).thenAnswer((_) => answer.future);
    final cubit = build();

    final first = cubit.keep('');
    final second = cubit.keep('');
    expect(cubit.state.isSubmitting, isTrue);
    answer.complete(Ok(keptVersion));
    await Future.wait([first, second]);
    await cubit.keep('');

    verify(() => keepProposal('proposal-v1')).called(1);
    expect(cubit.state.keptProposal, keptVersion);
    verifyZeroInteractions(sendMessage);
  });

  test('a refused keep sends no message', () async {
    when(() => keepProposal('proposal-v1'))
        .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));
    final cubit = build();

    await cubit.keep('Segue igual.');

    expect(cubit.state.failure, const NegotiationNetworkFailure());
    expect(cubit.state.keptProposal, isNull);
    verifyZeroInteractions(sendMessage);
  });
}
