import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';

enum ContractsOverviewStatus { idle, loading, ready, loadFailed }

class ContractsOverviewState extends Equatable {
  const ContractsOverviewState({
    this.status = ContractsOverviewStatus.idle,
    this.counts = const ContractListCounts(pending: 0, active: 0, closed: 0),
    this.pending = const [],
    this.active = const [],
    this.actionFailure,
  });

  final ContractsOverviewStatus status;

  final ContractListCounts counts;

  final List<ContractListItem> pending;

  final List<ContractListItem> active;

  final ContractFailure? actionFailure;

  @override
  List<Object?> get props => [status, counts, pending, active, actionFailure];
}
