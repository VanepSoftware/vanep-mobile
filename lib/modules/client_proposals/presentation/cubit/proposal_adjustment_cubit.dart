import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/request_proposal_adjustment.dart';

class ProposalAdjustmentCubit extends Cubit<ProposalAdjustmentState> {
  ProposalAdjustmentCubit({
    required ProposalAdjustmentForm form,
    required this.requestAdjustment,
    DateTime Function() clock = DateTime.now,
  }) : super(ProposalAdjustmentState(form: form, today: clock()));

  final RequestProposalAdjustment requestAdjustment;

  void changeForm(ProposalAdjustmentForm form) {
    emit(state.copyWith(form: form));
  }

  Future<void> send() async {
    if (!state.canSend) return;
    emit(state.copyWith(isSending: true));
    final form = state.form;
    final result = await requestAdjustment(form.proposal.token, form.draft);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(isSending: false, failure: failure),
        (proposal) => state.copyWith(isSending: false, sentProposal: proposal),
      ),
    );
  }
}
