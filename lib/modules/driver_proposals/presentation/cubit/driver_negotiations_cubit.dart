import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

class DriverNegotiationsCubit extends Cubit<DriverNegotiationsState> {
  DriverNegotiationsCubit({
    required this.listServiceRequests,
    this.clock = DateTime.now,
  }) : super(const DriverNegotiationsState());

  final ListDriverServiceRequests listServiceRequests;

  final DateTime Function() clock;

  // Bumped by each load, so the answer of an older one is dropped.
  int requestGeneration = 0;

  // A silent load is one nobody asked for, so its failure is not told.
  Future<void> load({bool isSilent = false}) async {
    final generation = ++requestGeneration;
    final onScreen = state.negotiations;
    if (state.negotiations == null) {
      emit(
        DriverNegotiationsState(
          status: DriverNegotiationsStatus.loading,
          segment: state.segment,
        ),
      );
    }
    final (open, closed) = await (
      listServiceRequests(statuses: openServiceRequestStatuses),
      listServiceRequests(statuses: driverClosedServiceRequestStatuses),
    ).wait;
    if (isClosed || generation != requestGeneration) return;
    switch ((open, closed)) {
      case (Ok(value: final firstPage), Ok(value: final closedFirstPage)):
        final negotiations = await loadUpTo(
          onScreen,
          DriverNegotiations.fromFirstPage(
            firstPage,
            loadedAt: clock(),
            closedFirstPage: closedFirstPage,
          ),
        );
        if (isClosed || generation != requestGeneration) return;
        emit(
          DriverNegotiationsState(
            status: DriverNegotiationsStatus.ready,
            negotiations: negotiations,
            segment: state.segment,
          ),
        );
      case _ when state.negotiations == null:
        emit(
          DriverNegotiationsState(
            status: DriverNegotiationsStatus.loadFailed,
            segment: state.segment,
          ),
        );
      case (Err(error: final failure), _) || (_, Err(error: final failure)):
        if (!isSilent) emit(state.copyWith(actionFailure: failure));
    }
  }

  // Reads again every page already on screen, so a reload does not shorten
  // the list under who is reading it.
  Future<DriverNegotiations> loadUpTo(
    DriverNegotiations? onScreen,
    DriverNegotiations firstPages,
  ) async {
    var negotiations = firstPages;
    if (onScreen == null) return negotiations;
    while (negotiations.hasMore && negotiations.page < onScreen.page) {
      final page = negotiations.page + 1;
      final next = (await listServiceRequests(
        statuses: openServiceRequestStatuses,
        page: page,
      )).valueOrNull;
      if (next == null) break;
      negotiations = negotiations.withNextPage(next, page: page);
    }
    while (negotiations.hasMoreClosed &&
        negotiations.closedPage < onScreen.closedPage) {
      final page = negotiations.closedPage + 1;
      final next = (await listServiceRequests(
        statuses: driverClosedServiceRequestStatuses,
        page: page,
      )).valueOrNull;
      if (next == null) break;
      negotiations = negotiations.withNextClosedPage(next, page: page);
    }
    return negotiations;
  }

  Future<void> loadMore() async {
    final negotiations = state.negotiations;
    if (negotiations == null || !negotiations.hasMore) return;
    await loadNextPage(
      negotiations,
      statuses: openServiceRequestStatuses,
      page: negotiations.page + 1,
      append: negotiations.withNextPage,
    );
  }

  Future<void> loadMoreClosed() async {
    final negotiations = state.negotiations;
    if (negotiations == null || !negotiations.hasMoreClosed) return;
    await loadNextPage(
      negotiations,
      statuses: driverClosedServiceRequestStatuses,
      page: negotiations.closedPage + 1,
      append: negotiations.withNextClosedPage,
    );
  }

  Future<void> loadNextPage(
    DriverNegotiations negotiations, {
    required Set<ServiceRequestStatus> statuses,
    required int page,
    required DriverNegotiations Function(
      NegotiationPage<DriverServiceRequest> nextPage, {
      required int page,
    })
    append,
  }) async {
    if (state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));
    final result = await listServiceRequests(statuses: statuses, page: page);
    if (isClosed || !identical(state.negotiations, negotiations)) return;
    emit(
      result.fold(
        (failure) =>
            state.copyWith(isLoadingMore: false, actionFailure: failure),
        (nextPage) => state.copyWith(
          negotiations: append(nextPage, page: page),
          isLoadingMore: false,
        ),
      ),
    );
  }

  void selectSegment(DriverProposalsSegment segment) {
    emit(state.copyWith(segment: segment));
  }
}
