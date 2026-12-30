import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/conversations/domain/usecases/send_conversation_message.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/keep_proposal.dart';

const keepProposalMessageMaxLength = 300;

class KeepProposalCubit extends Cubit<KeepProposalState> {
  KeepProposalCubit({
    required this.proposalToken,
    required this.keepProposal,
    required this.sendMessage,
    this.conversationToken,
  }) : super(const KeepProposalState());

  final String proposalToken;

  final String? conversationToken;

  final KeepProposal keepProposal;

  final SendConversationMessage sendMessage;

  Future<void> keep(String message) async {
    if (state.isSubmitting || state.keptProposal != null) return;
    emit(const KeepProposalState(isSubmitting: true));
    final result = await keepProposal(proposalToken);
    if (isClosed) return;
    final kept = result.valueOrNull;
    if (kept == null) {
      emit(KeepProposalState(failure: result.errorOrNull));
      return;
    }
    var hasMessageFailed = false;
    final conversationToken = this.conversationToken;
    if (conversationToken != null && message.trim().isNotEmpty) {
      final sent = await sendMessage(
        conversationToken: conversationToken,
        body: message,
      );
      hasMessageFailed = sent.errorOrNull != null;
    }
    if (isClosed) return;
    emit(
      KeepProposalState(keptProposal: kept, hasMessageFailed: hasMessageFailed),
    );
  }
}
