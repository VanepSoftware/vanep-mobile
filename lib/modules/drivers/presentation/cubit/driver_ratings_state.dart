import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';

enum DriverRatingsStatus { loading, ready, loadFailed }

class DriverRatingsState extends Equatable {
  const DriverRatingsState({
    this.status = DriverRatingsStatus.loading,
    this.items = const [],
    this.isLast = true,
    this.nextPage = 0,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  final DriverRatingsStatus status;

  final List<DriverProfileRating> items;

  final bool isLast;

  final int nextPage;

  final bool isLoadingMore;

  // Set when a next page fails, so scrolling stops asking for it again until
  // the list is reloaded.
  final bool loadMoreFailed;

  bool get canLoadMore =>
      status == DriverRatingsStatus.ready &&
      !isLast &&
      !isLoadingMore &&
      !loadMoreFailed;

  DriverRatingsState copyWith({
    List<DriverProfileRating>? items,
    bool? isLast,
    int? nextPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) {
    return DriverRatingsState(
      status: status,
      items: items ?? this.items,
      isLast: isLast ?? this.isLast,
      nextPage: nextPage ?? this.nextPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    isLast,
    nextPage,
    isLoadingMore,
    loadMoreFailed,
  ];
}
