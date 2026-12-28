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
