import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';

enum DriverContractsOverviewStatus { idle, loading, ready, loadFailed }

class DriverContractsOverviewState extends Equatable {
  const DriverContractsOverviewState({
    this.status = DriverContractsOverviewStatus.idle,
    this.counts = const ContractListCounts(pending: 0, active: 0, closed: 0),
    this.pending = const [],
    this.active = const [],
    this.actionFailure,
  });

  final DriverContractsOverviewStatus status;

  final ContractListCounts counts;

  // At most contractPreviewSize rows of each group, in the back's order.
  final List<ContractListItem> pending;

  final List<ContractListItem> active;

  final ContractFailure? actionFailure;

  @override
  List<Object?> get props => [status, counts, pending, active, actionFailure];
}
