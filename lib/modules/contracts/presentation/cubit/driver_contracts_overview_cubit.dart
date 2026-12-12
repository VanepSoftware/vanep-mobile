import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/count_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_state.dart';

const contractPreviewSize = 5;

class DriverContractsOverviewCubit extends Cubit<DriverContractsOverviewState> {
  DriverContractsOverviewCubit({
    required this.countMyContracts,
    required this.listMyContracts,
  }) : super(const DriverContractsOverviewState());

  final CountMyContracts countMyContracts;

  final ListMyContracts listMyContracts;

  // Bumped by each load, so the answer of an older one is dropped.
  int requestGeneration = 0;

  Future<void> loadOnce() async {
    if (state.status == DriverContractsOverviewStatus.idle) await load();
  }

  Future<void> load() async {
    // A reload awaited after a screen closes may land on a disposed cubit.
    if (isClosed) return;
    final generation = ++requestGeneration;
    final keepsRows = state.status == DriverContractsOverviewStatus.ready;
    // A warning still on the state would make the same failure, if it
    // happens again, an equal state that is never emitted nor shown.
    emit(
      keepsRows
          ? DriverContractsOverviewState(
              status: state.status,
              counts: state.counts,
              pending: state.pending,
              active: state.active,
            )
          : const DriverContractsOverviewState(
              status: DriverContractsOverviewStatus.loading,
            ),
    );
    final result = await loadOverview();
    if (isClosed || generation != requestGeneration) return;
    switch (result) {
      case Ok(value: final overview):
        emit(overview);
      case Err(error: final failure) when keepsRows:
        emit(
          DriverContractsOverviewState(
            status: state.status,
            counts: state.counts,
            pending: state.pending,
            active: state.active,
            actionFailure: failure,
          ),
        );
      case Err():
        emit(
          const DriverContractsOverviewState(
            status: DriverContractsOverviewStatus.loadFailed,
          ),
        );
    }
  }

  Future<Result<ContractFailure, DriverContractsOverviewState>>
  loadOverview() async {
    final ContractListCounts counts;
    switch (await countMyContracts()) {
      case Ok(:final value):
        counts = value;
      case Err(:final error):
        return Err(error);
    }
    final [pending, active] = await Future.wait([
      previewOf(ContractListGroup.pending, total: counts.pending),
      previewOf(ContractListGroup.active, total: counts.active),
    ]);
    return switch ((pending, active)) {
      (Ok(value: final pendingRows), Ok(value: final activeRows)) => Ok(
        DriverContractsOverviewState(
          status: DriverContractsOverviewStatus.ready,
          counts: counts,
          pending: pendingRows,
          active: activeRows,
        ),
      ),
      (Err(:final error), _) || (_, Err(:final error)) => Err(error),
    };
  }

  Future<Result<ContractFailure, List<ContractListItem>>> previewOf(
    ContractListGroup group, {
    required int total,
  }) async {
    if (total == 0) return const Ok([]);
    return (await listMyContracts(group: group, page: 0)).fold(
      Err.new,
      (page) => Ok(page.items.take(contractPreviewSize).toList()),
    );
  }
}
