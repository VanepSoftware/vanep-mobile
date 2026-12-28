import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_driver_negotiation.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_request_vans.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/open_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// A document, the address or a period the API refuses: the driver changes it
// and sends again.
bool canBeFixedInReview(NegotiationFailure failure) {
  return failure is NegotiationRejectedFailure ||
      failure is NegotiationInvalidFailure;
}

class DriverNegotiationCubit extends Cubit<DriverNegotiationState> {
  DriverNegotiationCubit({
    required this.requestToken,
    required this.loadDriverNegotiation,
    required this.loadRequestVans,
    required this.openServiceRequest,
    required this.sendProposal,
  }) : super(const DriverNegotiationState());

  final String requestToken;

  final LoadDriverNegotiation loadDriverNegotiation;

  final LoadRequestVans loadRequestVans;

  final OpenServiceRequest openServiceRequest;

  final SendProposal sendProposal;

  bool hasMarkedAsOpened = false;

  // Bumped by each read and by each answer that changes the negotiation, so
  // an older read that arrives late is dropped.
  int requestGeneration = 0;

  Future<void> load() async {
    final generation = ++requestGeneration;
    if (state.detail == null) emit(const DriverNegotiationState());
    final result = await loadDriverNegotiation(requestToken);
    if (isClosed || generation != requestGeneration) return;
    switch (result) {
      case Ok(value: final detail):
        await showNegotiation(detail, generation: generation);
      case Err(error: final failure):
        showLoadFailure(failure);
    }
  }

  // Reads in place without the driver asking, so it stays silent when it fails
  // and leaves alone an acceptance under way.
  Future<void> refresh() async {
    if (!canRefresh) return;
    final generation = ++requestGeneration;
    final result = await loadDriverNegotiation(requestToken);
    if (isClosed || generation != requestGeneration) return;
    final detail = result.valueOrNull;
    if (detail != null) await showNegotiation(detail, generation: generation);
  }

  bool get canRefresh =>
      state.detail != null && !state.isAccepting && state.sentProposal == null;

  Future<void> showNegotiation(
    DriverNegotiationDetail detail, {
    required int generation,
  }) async {
    markAsOpened(detail.request);
    final vans = detail.stage == DriverNegotiationStage.open
        ? await loadRequestVans(detail.request)
        : null;
    if (isClosed || generation != requestGeneration) return;
    emit(
      state.copyWith(
        status: DriverNegotiationStatus.ready,
        detail: detail,
        vans: vans,
      ),
    );
  }

  // Only takes the "Novo" out of the list, so a failure is not told.
  void markAsOpened(DriverServiceRequest request) {
    if (request.openedAt != null || hasMarkedAsOpened) return;
    hasMarkedAsOpened = true;
    unawaited(openServiceRequest(request.token));
  }

  void chooseVan(String vehicleToken) {
    emit(state.copyWith(chosenVanToken: vehicleToken));
  }

  // Swaps the kept version in at once, so the page does not wait for a reload.
  void showKept(Proposal kept) {
    final detail = state.detail;
    if (detail == null) return;
    requestGeneration++;
    emit(state.copyWith(detail: detail.replacingVersion(kept)));
  }

  // Accepting is sending a new version with everything the family asked. The
  // family may ask for something else while the driver confirms, so it only
  // sends exactly what the driver was shown.
  Future<void> acceptAdjustments(ProposalDraft confirmed) async {
    final detail = state.detail;
    final proposal = detail?.latestProposal;
    if (detail == null || proposal == null || state.isAccepting) return;
    if (applyPendingAdjustments(proposal, detail.request) != confirmed) return;
    requestGeneration++;
    emit(state.copyWith(isAccepting: true));
    final result = await sendProposal(confirmed);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => canBeFixedInReview(failure)
            ? state.copyWith(needsReviewToAccept: true, isAccepting: false)
            : state.copyWith(actionFailure: failure, isAccepting: false),
        (sent) => state.copyWith(sentProposal: sent, isAccepting: false),
      ),
    );
  }

  Future<void> closeSent() {
    emit(const DriverNegotiationState());
    return load();
  }

  void showLoadFailure(NegotiationFailure failure) {
    if (failure is NegotiationNotFoundFailure) {
      emit(
        const DriverNegotiationState(status: DriverNegotiationStatus.notFound),
      );
    } else if (state.detail != null) {
      emit(state.copyWith(actionFailure: failure));
    } else {
      emit(
        const DriverNegotiationState(
          status: DriverNegotiationStatus.loadFailed,
        ),
      );
    }
  }
}
