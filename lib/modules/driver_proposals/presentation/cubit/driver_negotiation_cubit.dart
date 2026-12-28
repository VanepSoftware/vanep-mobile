import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_driver_negotiation.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_request_vans.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/open_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';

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

  Future<void> load() async {
    if (state.detail == null) emit(const DriverNegotiationState());
    final result = await loadDriverNegotiation(requestToken);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final detail):
        await showNegotiation(detail);
      case Err(error: final failure):
        showLoadFailure(failure);
    }
  }

  Future<void> showNegotiation(DriverNegotiationDetail detail) async {
    markAsOpened(detail.request);
    final vans = detail.stage == DriverNegotiationStage.open
        ? await loadRequestVans(detail.request)
        : null;
    if (isClosed) return;
    emit(
      state.copyWith(
        status: DriverNegotiationStatus.ready,
        detail: detail,
        vans: vans,
        chosenVanToken: resolveChosenVan(vans)?.van.token,
      ),
    );
  }

  // Only takes the "Novo" out of the list, so a failure is not told.
  void markAsOpened(DriverServiceRequest request) {
    if (request.openedAt != null || hasMarkedAsOpened) return;
    hasMarkedAsOpened = true;
    unawaited(openServiceRequest(request.token));
  }

  VanOption? resolveChosenVan(List<VanOption>? vans) {
    if (vans == null) return null;
    final offerable = vans.where((option) => option.canOffer);
    return offerable
            .where((option) => option.van.token == state.chosenVanToken)
            .firstOrNull ??
        offerable
            .where((option) => option.hasEnoughSeats ?? false)
            .firstOrNull ??
        offerable.firstOrNull ??
        vans.firstOrNull;
  }

  void chooseVan(String vehicleToken) {
    emit(state.copyWith(chosenVanToken: vehicleToken));
  }

  // Swaps the kept version in at once, so the page does not wait for a reload.
  void showKept(Proposal kept) {
    final detail = state.detail;
    if (detail == null) return;
    emit(state.copyWith(detail: detail.replacingVersion(kept)));
  }

  // Accepting is sending a new version with everything the family asked.
  Future<void> acceptAdjustments() async {
    final detail = state.detail;
    final proposal = detail?.latestProposal;
    if (detail == null || proposal == null || state.isAccepting) return;
    emit(state.copyWith(isAccepting: true));
    final result = await sendProposal(
      applyPendingAdjustments(proposal, detail.request),
    );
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
