import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';

// The waits between the automatic reads of a contract whose PDF the back is
// still generating, each counted from the previous answer (~32 s in all).
const contractDocumentPollDelays = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 3),
  Duration(seconds: 5),
  Duration(seconds: 8),
  Duration(seconds: 13),
];

class ContractDetailCubit extends Cubit<ContractDetailState> {
  ContractDetailCubit({
    required this.contractToken,
    required this.findContract,
    required this.findContractSummary,
    this.pollDelays = contractDocumentPollDelays,
  }) : super(const ContractDetailState());

  final String contractToken;

  final FindContract findContract;

  final FindContractSummary findContractSummary;

  final List<Duration> pollDelays;

  int pollsDone = 0;

  Timer? pollTimer;

  bool isPaused = false;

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
    // The summary comes from the terms saved at the acceptance, so it is
    // there in any state of the PDF.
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
    followDocument();
  }

  // Reads the contract again in place (pull to refresh, "Atualizar" and the
  // automatic reads), keeping the summary, which does not change with the PDF.
  Future<void> refresh() async {
    if (state.status != ContractDetailStatus.ready) return;
    final contract = (await findContract(contractToken)).valueOrNull;
    if (isClosed) return;
    if (contract != null) {
      emit(
        ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: contract,
          summary: state.summary,
          isDocumentSlow: state.isDocumentSlow,
        ),
      );
    }
    followDocument();
  }

  // While the PDF is pending and the app is in the foreground, schedules the
  // next automatic read; once they run out, the document is slow.
  void followDocument() {
    pollTimer?.cancel();
    pollTimer = null;
    final isPending =
        state.contract?.document?.availability ==
        ContractDocumentAvailability.pending;
    final isSlow = isPending && pollsDone >= pollDelays.length;
    if (isSlow != state.isDocumentSlow) {
      emit(
        ContractDetailState(
          status: state.status,
          contract: state.contract,
          summary: state.summary,
          isDocumentSlow: isSlow,
        ),
      );
    }
    if (!isPending || isSlow || isPaused) return;
    pollTimer = Timer(pollDelays[pollsDone], () {
      pollsDone++;
      pollTimer = null;
      refresh();
    });
  }

  void pause() {
    isPaused = true;
    pollTimer?.cancel();
    pollTimer = null;
  }

  // Back in the foreground, a document that is not ready is read once, and a
  // pending one goes on with the reads that were left.
  void resume() {
    if (!isPaused) return;
    isPaused = false;
    if (hasDocumentToWaitFor(state.contract)) refresh();
  }

  @override
  Future<void> close() {
    pollTimer?.cancel();
    return super.close();
  }
}

bool hasDocumentToWaitFor(Contract? contract) {
  final document = contract?.document;
  return document != null &&
      document.availability != ContractDocumentAvailability.ready;
}

ContractDetailStatus statusOfFailure(ContractFailure? failure) {
  return switch (failure) {
    ContractFailure.notFound ||
    ContractFailure.forbidden => ContractDetailStatus.unavailable,
    _ => ContractDetailStatus.failed,
  };
}
