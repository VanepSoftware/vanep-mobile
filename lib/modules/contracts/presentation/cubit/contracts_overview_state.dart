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
    this.hasEveryActive = true,
    this.actionFailure,
  });

  final ContractsOverviewStatus status;

  final ContractListCounts counts;

  final List<ContractListItem> pending;

  // The first page of the contracts in progress, which the driver splits
  // into "Início em breve" and "Em vigor".
  final List<ContractListItem> active;

  // Whether that page holds the whole group, so each part can be counted.
  final bool hasEveryActive;

  final ContractFailure? actionFailure;

  @override
  List<Object?> get props => [
    status,
    counts,
    pending,
    active,
    hasEveryActive,
    actionFailure,
  ];
}
