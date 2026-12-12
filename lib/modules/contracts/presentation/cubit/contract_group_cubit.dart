import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_state.dart';

const contractSearchDelay = Duration(milliseconds: 300);

class ContractGroupCubit extends Cubit<ContractGroupState> {
  ContractGroupCubit({
    required this.listMyContracts,
    required this.group,
    this.searchDelay = contractSearchDelay,
  }) : super(const ContractGroupState());

  final ListMyContracts listMyContracts;

  final ContractListGroup group;

  final Duration searchDelay;

  Timer? searchTimer;

  // Each first page bumps it, so the answer of an older search or refresh
  // that arrives late is dropped.
  int requestGeneration = 0;

  Future<void> load() => loadFirstPage(state.query);

  void search(String text) {
    searchTimer?.cancel();
    final query = text.trim();
    if (query == state.query) return;
    searchTimer = Timer(searchDelay, () => loadFirstPage(query));
  }

  Future<void> loadFirstPage(String query) async {
    final generation = ++requestGeneration;
    final keepsItems =
        state.status == ContractGroupStatus.ready && query == state.query;
    if (!keepsItems) emit(ContractGroupState(query: query));
    final result = await listMyContracts(
      group: group,
      page: 0,
      query: query.isEmpty ? null : query,
    );
    if (isClosed || generation != requestGeneration) return;
    switch (result) {
      case Ok(value: final page):
        emit(
          ContractGroupState(
            status: ContractGroupStatus.ready,
            items: page.items,
            isLast: page.isLast,
            totalElements: page.totalElements,
            nextPage: 1,
            query: query,
          ),
        );
        await skipEmptyPage(page);
      case Err(error: final failure) when keepsItems:
        emit(state.copyWith(actionFailure: failure));
      case Err():
        emit(
          ContractGroupState(
            status: ContractGroupStatus.loadFailed,
            query: query,
          ),
        );
    }
  }

  Future<void> loadMore() async {
    if (!state.canLoadMore) return;
    final generation = requestGeneration;
    emit(state.copyWith(isLoadingMore: true));
    final result = await listMyContracts(
      group: group,
      page: state.nextPage,
      query: state.query.isEmpty ? null : state.query,
    );
    if (isClosed || generation != requestGeneration) return;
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
        await skipEmptyPage(page);
      case Err(error: final failure):
        emit(state.copyWith(isLoadingMore: false, actionFailure: failure));
    }
  }

  // The datasource leaves out contracts of a status the app does not know,
  // so a page may come empty before the end; scrolling would never ask again.
  Future<void> skipEmptyPage(ContractListPage page) async {
    if (page.items.isEmpty && !page.isLast) await loadMore();
  }

  @override
  Future<void> close() {
    searchTimer?.cancel();
    return super.close();
  }
}
