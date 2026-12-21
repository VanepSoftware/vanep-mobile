import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

class DriverNegotiationsCubit extends Cubit<DriverNegotiationsState> {
  DriverNegotiationsCubit({
    required this.listServiceRequests,
    this.clock = DateTime.now,
  }) : super(const DriverNegotiationsState());

  final ListDriverServiceRequests listServiceRequests;

  final DateTime Function() clock;

  Future<void> load() async {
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
    if (isClosed) return;
    switch ((open, closed)) {
      case (Ok(value: final firstPage), Ok(value: final closedFirstPage)):
        emit(
          DriverNegotiationsState(
            status: DriverNegotiationsStatus.ready,
            negotiations: DriverNegotiations.fromFirstPage(
              firstPage,
              loadedAt: clock(),
              closedFirstPage: closedFirstPage,
            ),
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
        emit(state.copyWith(actionFailure: failure));
    }
  }

  // The open requests come first, so the closed ones page in after them.
  Future<void> loadMore() async {
    final negotiations = state.negotiations;
    if (negotiations == null ||
        state.isLoadingMore ||
        !(negotiations.hasMore || negotiations.hasMoreClosed)) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true));
    final isOpenPage = negotiations.hasMore;
    final nextPage = isOpenPage
        ? negotiations.page + 1
        : negotiations.closedPage + 1;
    final result = await listServiceRequests(
      statuses: isOpenPage
          ? openServiceRequestStatuses
          : driverClosedServiceRequestStatuses,
      page: nextPage,
    );
    if (isClosed || !identical(state.negotiations, negotiations)) return;
    emit(
      result.fold(
        (failure) =>
            state.copyWith(isLoadingMore: false, actionFailure: failure),
        (page) => state.copyWith(
          negotiations: isOpenPage
              ? negotiations.withNextPage(page, page: nextPage)
              : negotiations.withNextClosedPage(page, page: nextPage),
          isLoadingMore: false,
        ),
      ),
    );
  }

  void selectSegment(DriverProposalsSegment segment) {
    emit(state.copyWith(segment: segment));
  }
}
