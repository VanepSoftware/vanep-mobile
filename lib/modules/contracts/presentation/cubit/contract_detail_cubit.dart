import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';

class ContractDetailCubit extends Cubit<ContractDetailState> {
  ContractDetailCubit({
    required this.contractToken,
    required this.findContract,
    required this.findContractSummary,
  }) : super(const ContractDetailState());

  final String contractToken;

  final FindContract findContract;

  final FindContractSummary findContractSummary;

  Future<void> load() async {
    emit(const ContractDetailState(status: ContractDetailStatus.loading));
    final (contractResult, summaryResult) = await (
      findContract(contractToken),
      findContractSummary(contractToken),
    ).wait;
    if (isClosed) return;
    final contract = contractResult.valueOrNull;
    final summary = summaryResult.valueOrNull;
    if (contract != null && summary != null) {
      emit(
        ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: contract,
          summary: summary,
        ),
      );
      return;
    }
    final failure = contractResult.errorOrNull ?? summaryResult.errorOrNull;
    emit(ContractDetailState(status: statusOfFailure(failure)));
  }
}

ContractDetailStatus statusOfFailure(ContractFailure? failure) {
  return switch (failure) {
    ContractFailure.notFound ||
    ContractFailure.forbidden => ContractDetailStatus.unavailable,
    _ => ContractDetailStatus.failed,
  };
}
