import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/decline_proposal.dart';

class ProposalDeclineCubit extends Cubit<ProposalDeclineState> {
  ProposalDeclineCubit({
    required this.proposalToken,
    required this.declineProposal,
  }) : super(const ProposalDeclineState());

  final String proposalToken;

  final DeclineProposal declineProposal;

  void selectReason(ProposalDeclineReason reason) {
    emit(state.copyWith(reason: reason));
  }

  void changeNote(String note) {
    emit(state.copyWith(note: note));
  }

  Future<void> send() async {
    final reason = state.reason;
    if (reason == null || !state.canSend) return;
    emit(state.copyWith(isSending: true));
    final result = await declineProposal(
      proposalToken,
      reason,
      note: state.note,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(isSending: false, failure: failure),
        (proposal) =>
            state.copyWith(isSending: false, declinedProposal: proposal),
      ),
    );
  }
}
