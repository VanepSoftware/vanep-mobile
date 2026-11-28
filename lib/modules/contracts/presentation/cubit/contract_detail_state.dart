import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';

enum ContractDetailStatus { initial, loading, ready, failed, unavailable }

class ContractDetailState extends Equatable {
  const ContractDetailState({
    this.status = ContractDetailStatus.initial,
    this.contract,
    this.summary,
  });

  final ContractDetailStatus status;

  final Contract? contract;

  final ContractSummary? summary;

  @override
  List<Object?> get props => [status, contract, summary];
}
