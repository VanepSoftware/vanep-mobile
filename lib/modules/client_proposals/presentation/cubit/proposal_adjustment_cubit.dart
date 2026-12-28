import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/request_proposal_adjustment.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';

class ProposalAdjustmentCubit extends Cubit<ProposalAdjustmentState> {
  ProposalAdjustmentCubit({
    required this.proposalToken,
    required this.requestAdjustment,
  }) : super(const ProposalAdjustmentState());

  final String proposalToken;

  final RequestProposalAdjustment requestAdjustment;

  void selectField(ProposalAdjustmentField field) {
    emit(state.copyWith(draft: state.draft.withField(field)));
  }

  void changeSuggestion(ProposalAdjustmentSuggestion? suggestion) {
    emit(state.copyWith(draft: state.draft.withSuggestion(suggestion)));
  }

  void changeNote(String value) {
    emit(state.copyWith(draft: state.draft.withNote(value)));
  }

  Future<void> send() async {
    if (!state.canSend) return;
    emit(state.copyWith(isSending: true));
    final result = await requestAdjustment(proposalToken, state.draft);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(failure: failure),
        (proposal) => state.copyWith(sentProposal: proposal),
      ),
    );
  }
}
