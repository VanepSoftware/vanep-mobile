import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/monthly_amount.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

enum ProposalComposerStatus { loading, ready, loadFailed }

enum ProposalComposerOutcome { sent, outdated }

const valuesStepErrors = {
  ProposalDraftError.totalAmountRequired,
  ProposalDraftError.totalBelowOneCentPerInstallment,
  ProposalDraftError.installmentsOutOfRange,
};

const scheduleStepErrors = {
  ProposalDraftError.studentWithoutLeg,
  ProposalDraftError.timeRequired,
};

Set<ProposalDraftError> errorsOfStep(
  Set<ProposalDraftError> errors,
  ProposalComposerStep step,
) {
  return switch (step) {
    ProposalComposerStep.price => errors.intersection(valuesStepErrors),
    ProposalComposerStep.schedule => errors.intersection(scheduleStepErrors),
    ProposalComposerStep.conditions =>
      errors.difference(valuesStepErrors).difference(scheduleStepErrors),
    ProposalComposerStep.review => errors,
  };
}

class ProposalComposerState extends Equatable {
  const ProposalComposerState({
    required this.today,
    this.status = ProposalComposerStatus.loading,
    this.setup,
    this.visitedSteps = const [ProposalComposerStep.price],
    this.keepsConditions = true,
    this.isSending = false,
    this.obstacle,
    this.failure,
    this.sentProposal,
  });

  final DateTime today;

  final ProposalComposerStatus status;

  final ProposalComposerSetup? setup;

  // The steps the driver went through; the last one is on the screen.
  final List<ProposalComposerStep> visitedSteps;

  final bool keepsConditions;

  final bool isSending;

  // Set only after the driver tried to send.
  final SendObstacle? obstacle;

  final NegotiationFailure? failure;

  final Proposal? sentProposal;

  ProposalDraft? get draft => setup?.draft;

  bool get isNewVersion => setup?.isNewVersion ?? false;

  ProposalComposerStep get step => visitedSteps.last;

  bool get cameFromReview =>
      step != ProposalComposerStep.review &&
      visitedSteps.contains(ProposalComposerStep.review);

  Set<ProposalDraftError> get errors {
    final setup = this.setup;
    if (setup == null) return const {};
    final found = validateProposalDraft(setup.draft, today: today);
    // With no van to offer there is nothing to choose here: it is told when
    // the proposal is sent.
    return setup.offerableVans.isEmpty
        ? found.difference({ProposalDraftError.vehicleRequired})
        : found;
  }

  Set<ProposalDraftError> get stepErrors => errorsOfStep(errors, step);

  bool get canContinue => stepErrors.isEmpty && !isSending;

  int? get monthlyAmountCents {
    final draft = this.draft;
    return draft == null ? null : monthlyAmountOf(draft);
  }

  // A failure is told once, so it is not carried over.
  ProposalComposerState copyWith({
    ProposalComposerSetup? setup,
    List<ProposalComposerStep>? visitedSteps,
    bool? keepsConditions,
    bool? isSending,
    SendObstacle? Function()? obstacle,
    NegotiationFailure? failure,
    Proposal? sentProposal,
  }) {
    return ProposalComposerState(
      today: today,
      status: status,
      setup: setup ?? this.setup,
      visitedSteps: visitedSteps ?? this.visitedSteps,
      keepsConditions: keepsConditions ?? this.keepsConditions,
      isSending: isSending ?? this.isSending,
      obstacle: obstacle == null ? this.obstacle : obstacle(),
      failure: failure,
      sentProposal: sentProposal ?? this.sentProposal,
    );
  }

  @override
  List<Object?> get props => [
    today,
    status,
    setup,
    visitedSteps,
    keepsConditions,
    isSending,
    obstacle,
    failure,
    sentProposal,
  ];
}
