import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_my_personal_address.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_proposal_composer.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/save_proposal_draft.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/send_composed_proposal.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/send_rejection.dart';

DateTime calendarDayOf(DateTime moment) {
  return DateTime(moment.year, moment.month, moment.day);
}

class ProposalComposerCubit extends Cubit<ProposalComposerState> {
  ProposalComposerCubit({
    required this.arguments,
    required this.loadProposalComposer,
    required this.loadVanSeats,
    required this.listMyVans,
    required this.loadMyCompliance,
    required this.findMyPersonalAddress,
    required this.saveProposalDraft,
    required this.sendComposedProposal,
    DateTime Function() clock = DateTime.now,
  }) : super(ProposalComposerState(today: calendarDayOf(clock())));

  final ProposalComposerArguments arguments;

  final LoadProposalComposer loadProposalComposer;

  final LoadVanSeats loadVanSeats;

  final ListMyVans listMyVans;

  final LoadMyCompliance loadMyCompliance;

  final FindMyPersonalAddress findMyPersonalAddress;

  final SaveProposalDraft saveProposalDraft;

  final SendComposedProposal sendComposedProposal;

  Future<void> load() async {
    emit(ProposalComposerState(today: state.today));
    final result = await loadProposalComposer(arguments);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ProposalComposerState(
          today: state.today,
          status: ProposalComposerStatus.loadFailed,
          failure: failure,
        ),
        (setup) => ProposalComposerState(
          today: state.today,
          status: ProposalComposerStatus.ready,
          setup: setup,
          visitedSteps: [arguments.firstStep],
        ),
      ),
    );
  }

  void goForward() {
    if (!state.canContinue || state.step == ProposalComposerStep.review) return;
    if (state.cameFromReview) {
      goBack();
      return;
    }
    final next = state.isNewVersion
        ? ProposalComposerStep.review
        : ProposalComposerStep.values[state.step.index + 1];
    emit(state.copyWith(visitedSteps: [...state.visitedSteps, next]));
  }

  // From the review: the step returns to it.
  void openStep(ProposalComposerStep step) {
    if (state.isSending) return;
    emit(state.copyWith(visitedSteps: [...state.visitedSteps, step]));
  }

  // False when there is no step behind, so the page can close.
  bool goBack() {
    if (state.isSending) return true;
    if (state.obstacle != null) {
      emit(state.copyWith(obstacle: () => null));
      return true;
    }
    if (state.visitedSteps.length == 1) return false;
    emit(
      state.copyWith(
        visitedSteps: state.visitedSteps.sublist(
          0,
          state.visitedSteps.length - 1,
        ),
      ),
    );
    return true;
  }

  Future<void> refreshVans() async {
    final result = await listMyVans();
    final setup = state.setup;
    if (isClosed || setup == null) return;
    if (result case Ok(value: final vans)) {
      showSetup(setup.withVans(vans));
      await refreshSeats();
    }
  }

  Future<void> refreshCompliance() async {
    final result = await loadMyCompliance();
    final setup = state.setup;
    if (isClosed || setup == null) return;
    if (result case Ok(value: final compliance)) {
      showSetup(setup.withCompliance(compliance));
    }
  }

  Future<void> refreshPersonalAddress() async {
    final result = await findMyPersonalAddress();
    final setup = state.setup;
    if (isClosed || setup == null) return;
    showSetup(setup.withPersonalAddress(personalAddressStatusOf(result)));
  }

  // Solving an obstacle leads to the next one or back to the review.
  void showSetup(ProposalComposerSetup setup) {
    emit(
      state.copyWith(
        setup: setup,
        obstacle: () => state.obstacle == null ? null : setup.sendObstacle,
      ),
    );
  }

  Future<void> refreshSeats() async {
    final setup = state.setup;
    if (setup == null) return;
    final day = setup.draft.startsOn ?? setup.request.desiredStartDate;
    final seats = await loadVanSeats(setup.vans, setup.request, day: day);
    final current = state.setup;
    if (isClosed || current == null) return;
    if (current.draft.startsOn != setup.draft.startsOn) return;
    emit(state.copyWith(setup: current.withSeats(seats)));
  }

  void changeDraft(ProposalDraft Function(ProposalDraft draft) change) {
    final setup = state.setup;
    if (setup == null || state.isSending) return;
    final draft = change(setup.draft);
    if (draft == setup.draft) return;
    emit(state.copyWith(setup: setup.withDraft(draft)));
    unawaited(
      saveProposalDraft(
        draft,
        previousProposalToken: arguments.previousProposalToken,
      ),
    );
  }

  // The driver thinks of the month; the API takes the total of the contract.
  void changeMonthlyAmount(int? cents) {
    changeDraft((draft) {
      final installments = draft.installments ?? proposalMaxInstallments;
      return draft.withTotalAmount(cents == null ? null : cents * installments);
    });
  }

  void changeInstallments(int installments) {
    final monthly = state.monthlyAmountCents;
    changeDraft(
      (draft) => draft
          .withInstallments(installments)
          .withTotalAmount(monthly == null ? null : monthly * installments),
    );
  }

  void changeStudentWeek(ProposalDraftItem week) {
    changeDraft((draft) => draft.withItem(week.dependentToken, (_) => week));
  }

  Future<void> changePeriod(DateTime startsOn, DateTime endsOn) async {
    final previousStart = state.draft?.startsOn;
    changeDraft((draft) => draft.withStartsOn(startsOn).withEndsOn(endsOn));
    if (previousStart != startsOn) await refreshSeats();
  }

  void changeDueDay(int day) => changeDraft((draft) => draft.withDueDay(day));

  void changeEnrollmentFee(int? cents) {
    changeDraft((draft) => draft.withEnrollmentFee(cents));
  }

  void changeAdjustmentPolicy(ProposalAdjustmentPolicy policy) {
    changeDraft((draft) => draft.withAdjustmentPolicy(policy));
  }

  void changeCancellationPolicy(ProposalCancellationPolicy policy) {
    changeDraft((draft) => draft.withCancellationPolicy(policy));
  }

  void chooseVehicle(String vehicleToken) {
    changeDraft((draft) => draft.withVehicle(vehicleToken));
  }

  void changeMessage(String message) {
    changeDraft((draft) => draft.withMessage(message));
  }

  void changeKeepsConditions(bool keepsConditions) {
    emit(state.copyWith(keepsConditions: keepsConditions));
  }

  Future<void> send() async {
    final setup = state.setup;
    if (setup == null || !state.canContinue) return;
    if (setup.sendObstacle case final obstacle?) {
      emit(state.copyWith(obstacle: () => obstacle));
      return;
    }
    emit(state.copyWith(isSending: true));
    final result = await sendComposedProposal(
      setup.draft,
      keepsConditions: setup.isNewVersion ? null : state.keepsConditions,
    );
    if (isClosed) return;
    result.fold(
      showSendFailure,
      (proposal) =>
          emit(state.copyWith(sentProposal: proposal, isSending: false)),
    );
  }

  void showSendFailure(NegotiationFailure failure) {
    final setup = state.setup!;
    switch (SendRejection.fromFailure(failure)) {
      case SendDriverAddressRequired():
        emit(
          state.copyWith(
            setup: setup.withPersonalAddress(PersonalAddressStatus.missing),
            obstacle: () => const MissingPersonalAddress(),
            isSending: false,
          ),
        );
      case SendCredentialsInvalid(:final failedCredentials):
        emit(
          state.copyWith(
            obstacle: () => setup.describeRefusedDocuments(failedCredentials),
            isSending: false,
          ),
        );
      case null:
        emit(state.copyWith(failure: failure, isSending: false));
    }
  }
}
