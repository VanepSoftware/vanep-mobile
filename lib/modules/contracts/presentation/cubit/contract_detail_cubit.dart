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

  // The back builds the summary from the contract document, so a contract
  // without one (old or created by the admin) has no summary to ask for.
  Future<void> load() async {
    emit(const ContractDetailState(status: ContractDetailStatus.loading));
    final contractResult = await findContract(contractToken);
    if (isClosed) return;
    final contract = contractResult.valueOrNull;
    if (contract == null) {
      emit(
        ContractDetailState(
          status: statusOfFailure(contractResult.errorOrNull),
        ),
      );
      return;
    }
    if (contract.document == null) {
      emit(
        ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: contract,
        ),
      );
      return;
    }
    final summaryResult = await findContractSummary(contractToken);
    if (isClosed) return;
    final summary = summaryResult.valueOrNull;
    emit(
      summary == null
          ? ContractDetailState(
              status: statusOfFailure(summaryResult.errorOrNull),
            )
          : ContractDetailState(
              status: ContractDetailStatus.ready,
              contract: contract,
              summary: summary,
            ),
    );
  }
}

ContractDetailStatus statusOfFailure(ContractFailure? failure) {
  return switch (failure) {
    ContractFailure.notFound ||
    ContractFailure.forbidden => ContractDetailStatus.unavailable,
    _ => ContractDetailStatus.failed,
  };
}
