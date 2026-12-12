import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/count_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_state.dart';

class ClientContractsCubit extends Cubit<ClientContractsState> {
  ClientContractsCubit({
    required this.countMyContracts,
    required this.listMyContracts,
  }) : super(const ClientContractsState());

  final CountMyContracts countMyContracts;

  final ListMyContracts listMyContracts;

  // Each load bumps it, so the answer of an older one is dropped.
  int requestGeneration = 0;

  // The generation whose counts have arrived. A next page is asked only when
  // it matches, so none is appended to a screen being reloaded.
  int settledGeneration = 0;

  Future<void> load() async {
    // A reload awaited after a screen closes may land on a disposed cubit.
    if (isClosed) return;
    final generation = ++requestGeneration;
    final keepsRows = state.status == ClientContractsStatus.ready;
    // A warning still on the state would make the same failure, if it
    // happens again, an equal state that is never emitted nor shown.
    emit(keepsRows ? state.copyWith() : const ClientContractsState());
    final result = await loadFirstPage();
    if (isClosed || generation != requestGeneration) return;
    settledGeneration = generation;
    switch (result) {
      case Ok(value: (final counts, final firstPage)):
        final loaded = ClientContractsState(
          status: ClientContractsStatus.ready,
          counts: counts,
          nextGroup: inProgressGroupAfter(null, counts),
        );
        if (firstPage == null) return emit(loaded);
        emit(appendPage(loaded, loaded.nextGroup!, firstPage));
        if (firstPage.isLast || firstPage.items.isEmpty) await loadMore();
      case Err(:final error) when keepsRows:
        emit(state.copyWith(isLoadingMore: false, actionFailure: error));
      case Err():
        emit(
          const ClientContractsState(status: ClientContractsStatus.loadFailed),
        );
    }
  }

  // The counts and, when there is a contract in progress, the first page of
  // its first group.
  Future<Result<ContractFailure, (ContractListCounts, ContractListPage?)>>
  loadFirstPage() async {
    final ContractListCounts counts;
    switch (await countMyContracts()) {
      case Ok(:final value):
        counts = value;
      case Err(:final error):
        return Err(error);
    }
    final group = inProgressGroupAfter(null, counts);
    if (group == null) return Ok((counts, null));
    return (await listMyContracts(
      group: group,
      page: 0,
    )).fold(Err.new, (page) => Ok((counts, page)));
  }

  Future<void> loadMore() async {
    final group = state.nextGroup;
    if (group == null ||
        !state.canLoadMore ||
        settledGeneration != requestGeneration) {
      return;
    }
    final generation = requestGeneration;
    emit(state.copyWith(isLoadingMore: true));
    final result = await listMyContracts(group: group, page: state.nextPage);
    if (isClosed || generation != requestGeneration) return;
    switch (result) {
      case Ok(value: final page):
        emit(appendPage(state, group, page));
        // The pending group ended or the page came without rows (unknown
        // statuses are left out): nothing new to scroll to, so go on.
        if (page.isLast || page.items.isEmpty) await loadMore();
      case Err(:final error):
        emit(
          state.copyWith(
            isLoadingMore: false,
            loadMoreFailed: true,
            actionFailure: error,
          ),
        );
    }
  }
}

ClientContractsState appendPage(
  ClientContractsState state,
  ContractListGroup group,
  ContractListPage page,
) {
  return state.copyWith(
    items: [...state.items, ...page.items],
    nextGroup: () =>
        page.isLast ? inProgressGroupAfter(group, state.counts) : group,
    nextPage: page.isLast ? 0 : state.nextPage + 1,
    isLoadingMore: false,
  );
}

// Pending contracts come first, then the active ones; a group without
// contracts is not asked.
ContractListGroup? inProgressGroupAfter(
  ContractListGroup? group,
  ContractListCounts counts,
) {
  if (group == null && counts.pending > 0) return ContractListGroup.pending;
  if (group != ContractListGroup.active && counts.active > 0) {
    return ContractListGroup.active;
  }
  return null;
}
