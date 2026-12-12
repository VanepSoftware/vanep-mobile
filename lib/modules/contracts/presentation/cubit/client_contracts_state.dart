import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';

enum ClientContractsStatus { loading, ready, loadFailed }

class ClientContractsState extends Equatable {
  const ClientContractsState({
    this.status = ClientContractsStatus.loading,
    this.counts = const ContractListCounts(pending: 0, active: 0, closed: 0),
    this.items = const [],
    this.nextGroup,
    this.nextPage = 0,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
    this.actionFailure,
  });

  final ClientContractsStatus status;

  final ContractListCounts counts;

  // Pending contracts first, then active ones, each in the back's order.
  final List<ContractListItem> items;

  // The group the next page comes from; null once both are read to the end.
  final ContractListGroup? nextGroup;

  final int nextPage;

  final bool isLoadingMore;

  // Set when a next page fails, so scrolling stops asking for it again until
  // the screen is reloaded.
  final bool loadMoreFailed;

  final ContractFailure? actionFailure;

  bool get canLoadMore =>
      status == ClientContractsStatus.ready &&
      nextGroup != null &&
      !isLoadingMore &&
      !loadMoreFailed;

  ClientContractsState copyWith({
    List<ContractListItem>? items,
    ContractListGroup? Function()? nextGroup,
    int? nextPage,
    bool? isLoadingMore,
    bool? loadMoreFailed,
    ContractFailure? actionFailure,
  }) {
    return ClientContractsState(
      status: status,
      counts: counts,
      items: items ?? this.items,
      nextGroup: nextGroup == null ? this.nextGroup : nextGroup(),
      nextPage: nextPage ?? this.nextPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      actionFailure: actionFailure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    counts,
    items,
    nextGroup,
    nextPage,
    isLoadingMore,
    loadMoreFailed,
    actionFailure,
  ];
}
