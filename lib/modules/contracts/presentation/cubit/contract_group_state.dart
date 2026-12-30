import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';

enum ContractGroupStatus { loading, ready, loadFailed }

class ContractGroupState extends Equatable {
  const ContractGroupState({
    this.status = ContractGroupStatus.loading,
    this.items = const [],
    this.isLast = true,
    this.groupTotal,
    this.nextPage = 0,
    this.query = '',
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.actionFailure,
  });

  final ContractGroupStatus status;

  final List<ContractListItem> items;

  final bool isLast;

  // How many contracts the group has, whatever a search finds.
  final int? groupTotal;

  final int nextPage;

  final String query;

  final bool isLoadingMore;

  // Set when a next page fails, so scrolling stops asking for it again until
  // the list is reloaded.
  final bool loadMoreFailed;

  final ContractFailure? actionFailure;

  bool get canLoadMore =>
      status == ContractGroupStatus.ready &&
      !isLast &&
      !isLoadingMore &&
      !loadMoreFailed;

  ContractGroupState copyWith({
    List<ContractListItem>? items,
    bool? isLast,
    int? nextPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    ContractFailure? actionFailure,
  }) {
    return ContractGroupState(
      status: status,
      items: items ?? this.items,
      isLast: isLast ?? this.isLast,
      groupTotal: groupTotal,
      nextPage: nextPage ?? this.nextPage,
      query: query,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      actionFailure: actionFailure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    isLast,
    groupTotal,
    nextPage,
    query,
    isLoadingMore,
    loadMoreFailed,
    actionFailure,
  ];
}
