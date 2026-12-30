import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/drivers/domain/usecases/list_driver_ratings.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_ratings_state.dart';

class DriverRatingsCubit extends Cubit<DriverRatingsState> {
  DriverRatingsCubit({
    required this.listDriverRatings,
    required this.driverToken,
  }) : super(const DriverRatingsState());

  final ListDriverRatings listDriverRatings;

  final String driverToken;

  Future<void> load() async {
    if (isClosed) return;
    emit(const DriverRatingsState());
    final result = await listDriverRatings(driverToken, page: 0);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final page):
        emit(
          DriverRatingsState(
            status: DriverRatingsStatus.ready,
            items: page.items,
            isLast: page.isLast,
            nextPage: 1,
          ),
        );
      case Err():
        emit(const DriverRatingsState(status: DriverRatingsStatus.loadFailed));
    }
  }

  Future<void> loadMore() async {
    if (!state.canLoadMore) return;
    emit(state.copyWith(isLoadingMore: true));
    final result = await listDriverRatings(driverToken, page: state.nextPage);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final page):
        emit(
          state.copyWith(
            items: [...state.items, ...page.items],
            isLast: page.isLast,
            nextPage: state.nextPage + 1,
            isLoadingMore: false,
          ),
        );
      case Err():
        emit(state.copyWith(isLoadingMore: false, loadMoreFailed: true));
    }
  }

  Future<void> retryLoadMore() async {
    emit(state.copyWith(loadMoreFailed: false));
    await loadMore();
  }
}
