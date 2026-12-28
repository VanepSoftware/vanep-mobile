import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/usecases/load_proposal_detail.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_detail.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/usecases/find_contract_readiness.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/accept_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/withdraw_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';

class ProposalDetailCubit extends Cubit<ProposalDetailState> {
  ProposalDetailCubit({
    required this.requestToken,
    required this.loadProposalDetail,
    required this.acceptProposal,
    required this.withdrawServiceRequest,
    required this.findContractReadiness,
    String? proposalToken,
  }) : super(ProposalDetailState(proposalToken: proposalToken));

  final String requestToken;

  final LoadProposalDetail loadProposalDetail;

  final AcceptProposal acceptProposal;

  final WithdrawServiceRequest withdrawServiceRequest;

  final FindContractReadiness findContractReadiness;

  // Bumped by each read and by each answer that changes the negotiation, so
  // an older read that arrives late is dropped.
  int requestGeneration = 0;

  Future<void> load() async {
    final generation = ++requestGeneration;
    if (!state.isReady) {
      emit(
        ProposalDetailState(
          status: ProposalDetailStatus.loading,
          proposalToken: state.proposalToken,
        ),
      );
    }
    final proposalToken = state.proposalToken;
    final result = await loadProposalDetail(
      requestToken,
      proposalToken: proposalToken,
    );
    if (isClosed || generation != requestGeneration) return;
    result.fold(
      showLoadFailure,
      (detail) => showDetail(detail, proposalToken: proposalToken),
    );
  }

  // Reads in place without the family asking, so it stays silent when it
  // fails and never takes the screen from an action under way.
  Future<void> refresh() async {
    if (!state.isReady || state.isActionBusy) return;
    final generation = ++requestGeneration;
    final proposalToken = state.proposalToken;
    final result = await loadProposalDetail(
      requestToken,
      proposalToken: proposalToken,
    );
    if (isClosed ||
        generation != requestGeneration ||
        !state.isReady ||
        state.isActionBusy ||
        state.proposalToken != proposalToken) {
      return;
    }
    final detail = result.valueOrNull;
    if (detail != null) showDetail(detail, proposalToken: proposalToken);
  }

  void showDetail(ProposalDetail detail, {required String? proposalToken}) {
    emit(
      ProposalDetailState(
        status: ProposalDetailStatus.ready,
        proposalToken: proposalToken ?? detail.proposal?.token,
        request: detail.request,
        proposal: detail.proposal,
        versions: detail.versions,
        otherProposals: detail.otherProposals,
      ),
    );
  }

  void showLoadFailure(NegotiationFailure failure) {
    if (failure is NegotiationNotFoundFailure) {
      emit(
        ProposalDetailState(
          status: ProposalDetailStatus.notFound,
          proposalToken: state.proposalToken,
        ),
      );
      return;
    }
    if (state.isReady) {
      emit(state.copyWith(actionFailure: failure));
      return;
    }
    emit(
      ProposalDetailState(
        status: ProposalDetailStatus.loadFailed,
        proposalToken: state.proposalToken,
        loadFailure: failure,
      ),
    );
  }

  Future<void> showVersion(String proposalToken) async {
    emit(state.copyWith(proposalToken: proposalToken));
    await load();
  }

  Future<void> loadAndRequestAccept() async {
    await load();
    await requestAccept();
  }

  Future<void> requestAccept() async {
    final proposal = state.proposal;
    if (proposal == null || !state.canAccept || state.isAcceptBusy) return;
    emit(state.copyWith(isCheckingAcceptance: true));
    final readiness = await findContractReadiness([
      for (final item in proposal.items) item.dependentToken,
    ]);
    if (isClosed ||
        !state.isCheckingAcceptance ||
        state.proposal?.token != proposal.token) {
      return;
    }
    final lacksAddress =
        readiness.valueOrNull?.lacksClientField(
          ContractReadinessField.address,
        ) ??
        false;
    emit(
      state.copyWith(
        acceptPrompt: lacksAddress
            ? const AcceptRejectionPrompt(AcceptRejection.clientAddressRequired)
            : const AcceptConsentPrompt(),
      ),
    );
  }

  Future<void> accept(ChildDataConsent consent) async {
    final proposal = state.proposal;
    if (proposal == null || !state.canAccept || state.isAcceptBusy) return;
    emit(state.copyWith(isAccepting: true));
    final result = await acceptProposal(proposal.token, consent: consent);
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        showAccepted(value);
      case Err(error: NegotiationNotFoundFailure()):
        emit(state.copyWith(status: ProposalDetailStatus.notFound));
      case Err(:final error):
        await showAcceptFailure(error);
    }
  }

  Future<void> showAcceptFailure(NegotiationFailure failure) async {
    final prompt = acceptPromptOf(failure);
    if (prompt != null) {
      emit(state.copyWith(acceptPrompt: prompt));
      return;
    }
    emit(state.copyWith(actionFailure: failure));
    if (isNegotiationOutdated(failure)) await load();
  }

  void showAccepted(Proposal accepted) {
    requestGeneration++;
    emit(state.copyWith(proposal: accepted, acceptedProposal: accepted));
  }

  Future<void> cancelRequest() async {
    if (!state.isReady || state.isCancelling) return;
    emit(state.copyWith(isCancelling: true));
    final result = await withdrawServiceRequest(requestToken);
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        requestGeneration++;
        emit(state.copyWith(request: value));
      case Err(:final error):
        emit(state.copyWith(actionFailure: error));
        if (isNegotiationOutdated(error)) await load();
    }
  }
}

AcceptPrompt? acceptPromptOf(NegotiationFailure failure) {
  return switch (AcceptRejection.fromFailure(failure)) {
    null => null,
    AcceptRejection.consentRequired => const AcceptConsentPrompt(),
    final rejection => AcceptRejectionPrompt(rejection),
  };
}
