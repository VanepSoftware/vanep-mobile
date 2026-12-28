import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_acceptance.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

enum ProposalDetailStatus { initial, loading, ready, loadFailed, notFound }

sealed class AcceptPrompt extends Equatable {
  const AcceptPrompt();

  @override
  List<Object?> get props => const [];
}

final class AcceptConsentPrompt extends AcceptPrompt {
  const AcceptConsentPrompt();
}

final class AcceptRejectionPrompt extends AcceptPrompt {
  const AcceptRejectionPrompt(this.rejection);

  final AcceptRejection rejection;

  @override
  List<Object?> get props => [rejection];
}

class ProposalDetailState extends Equatable {
  const ProposalDetailState({
    this.status = ProposalDetailStatus.initial,
    this.proposalToken,
    this.request,
    this.proposal,
    this.versions = const [],
    this.otherProposals = const [],
    this.loadFailure,
    this.isCheckingAcceptance = false,
    this.isAccepting = false,
    this.acceptPrompt,
    this.actionFailure,
    this.acceptedProposal,
    this.isCancelling = false,
  });

  final ProposalDetailStatus status;

  final String? proposalToken;

  final ClientServiceRequest? request;

  final Proposal? proposal;

  final List<Proposal> versions;

  final List<ClientServiceRequest> otherProposals;

  final NegotiationFailure? loadFailure;

  final bool isCheckingAcceptance;

  final bool isAccepting;

  final AcceptPrompt? acceptPrompt;

  final NegotiationFailure? actionFailure;

  final Proposal? acceptedProposal;

  final bool isCancelling;

  bool get isRequestMode => proposalToken == null;

  bool get isReady => status == ProposalDetailStatus.ready && request != null;

  NegotiationStage? get stage => switch (request) {
    final request? => negotiationStageOf(request, proposal),
    null => null,
  };

  bool get canAccept => proposal?.canBeAccepted ?? false;

  bool get isAcceptBusy => isCheckingAcceptance || isAccepting;

  Proposal? get previousVersion {
    final version = proposal?.version;
    if (version == null) return null;
    for (final candidate in versions) {
      if (candidate.version == version - 1) return candidate;
    }
    return null;
  }

  String? get currentVersionToken {
    final currentToken = request?.currentProposal?.token;
    final proposal = this.proposal;
    if (proposal == null || proposal.status != ProposalStatus.superseded) {
      return null;
    }
    return currentToken == proposal.token ? null : currentToken;
  }

  List<NegotiationEvent> get history {
    final request = this.request;
    if (request == null) return const [];
    return buildNegotiationHistory(request, versions);
  }

  ProposalDetailState copyWith({
    ProposalDetailStatus? status,
    String? proposalToken,
    ClientServiceRequest? request,
    Proposal? proposal,
    List<Proposal>? versions,
    bool? isCheckingAcceptance,
    bool? isAccepting,
    AcceptPrompt? acceptPrompt,
    NegotiationFailure? actionFailure,
    Proposal? acceptedProposal,
    bool? isCancelling,
  }) {
    return ProposalDetailState(
      status: status ?? this.status,
      proposalToken: proposalToken ?? this.proposalToken,
      request: request ?? this.request,
      proposal: proposal ?? this.proposal,
      versions: versions ?? this.versions,
      otherProposals: otherProposals,
      loadFailure: loadFailure,
      isCheckingAcceptance: isCheckingAcceptance ?? false,
      isAccepting: isAccepting ?? false,
      acceptPrompt: acceptPrompt,
      actionFailure: actionFailure,
      acceptedProposal: acceptedProposal,
      isCancelling: isCancelling ?? false,
    );
  }

  @override
  List<Object?> get props => [
    status,
    proposalToken,
    request,
    proposal,
    versions,
    otherProposals,
    loadFailure,
    isCheckingAcceptance,
    isAccepting,
    acceptPrompt,
    actionFailure,
    acceptedProposal,
    isCancelling,
  ];
}
