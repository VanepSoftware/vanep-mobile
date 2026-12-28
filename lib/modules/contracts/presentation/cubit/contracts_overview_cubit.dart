import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/count_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_state.dart';

const contractPreviewSize = 5;

class ContractsOverviewCubit extends Cubit<ContractsOverviewState> {
  ContractsOverviewCubit({
    required this.countMyContracts,
    required this.listMyContracts,
  }) : super(const ContractsOverviewState());

  final CountMyContracts countMyContracts;

  final ListMyContracts listMyContracts;

  // Bumped by each load, so the answer of an older one is dropped.
  int requestGeneration = 0;

  Future<void> loadOnce() async {
    if (state.status == ContractsOverviewStatus.idle) await load();
  }

  // A silent load is one nobody asked for, so its failure is not told.
  Future<void> load({bool isSilent = false}) async {
    // A reload awaited after a screen closes may land on a disposed cubit.
    if (isClosed) return;
    final generation = ++requestGeneration;
    final keepsRows = state.status == ContractsOverviewStatus.ready;
    // A warning still on the state would make the same failure, if it
    // happens again, an equal state that is never emitted nor shown.
    emit(
      keepsRows
          ? ContractsOverviewState(
              status: state.status,
              counts: state.counts,
              pending: state.pending,
              active: state.active,
            )
          : const ContractsOverviewState(
              status: ContractsOverviewStatus.loading,
            ),
    );
    final result = await loadOverview();
    if (isClosed || generation != requestGeneration) return;
    switch (result) {
      case Ok(value: final overview):
        emit(overview);
      case Err(error: final failure) when keepsRows:
        emit(
          ContractsOverviewState(
            status: state.status,
            counts: state.counts,
            pending: state.pending,
            active: state.active,
            actionFailure: isSilent ? null : failure,
          ),
        );
      case Err():
        emit(
          const ContractsOverviewState(
            status: ContractsOverviewStatus.loadFailed,
          ),
        );
    }
  }

  Future<Result<ContractFailure, ContractsOverviewState>> loadOverview() async {
    final ContractListCounts counts;
    switch (await countMyContracts()) {
      case Ok(:final value):
        counts = value;
      case Err(:final error):
        return Err(error);
    }
    final [pending, active] = await Future.wait([
      firstPageOf(ContractListGroup.pending, total: counts.pending),
      firstPageOf(ContractListGroup.active, total: counts.active),
    ]);
    return switch ((pending, active)) {
      (Ok(value: final pendingPage), Ok(value: final activePage)) => Ok(
        ContractsOverviewState(
          status: ContractsOverviewStatus.ready,
          counts: counts,
          pending: pendingPage.items.take(contractPreviewSize).toList(),
          active: activePage.items.take(contractPreviewSize).toList(),
        ),
      ),
      (Err(:final error), _) || (_, Err(:final error)) => Err(error),
    };
  }

  Future<Result<ContractFailure, ContractListPage>> firstPageOf(
    ContractListGroup group, {
    required int total,
  }) async {
    if (total == 0) {
      return const Ok(
        ContractListPage(items: [], isLast: true, totalElements: 0),
      );
    }
    return listMyContracts(group: group, page: 0);
  }
}
