import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/refuse_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';

enum ContractRefusalStatus { choosing, sending, refused, failed }

enum ContractRefusalExit {
  refused,
  alreadySigned,
  notAwaiting,
  disabled,
  unavailable,
}

class ContractRefusalOutcome extends Equatable {
  const ContractRefusalOutcome(this.exit, {this.contract});

  final ContractRefusalExit exit;

  // The contract the back answered with, shown without another read.
  final Contract? contract;

  @override
  List<Object?> get props => [exit, contract];
}

class ContractRefusalState extends Equatable {
  const ContractRefusalState({
    this.status = ContractRefusalStatus.choosing,
    this.reason,
    this.note = '',
    this.failure,
    this.contract,
  });

  final ContractRefusalStatus status;

  final ContractRefusalReason? reason;

  final String note;

  final ContractRefusalFailure? failure;

  final Contract? contract;

  bool get isSending => status == ContractRefusalStatus.sending;

  bool get canSend {
    final reason = this.reason;
    if (reason == null ||
        isSending ||
        failure == ContractRefusalFailure.reasonNotAllowed) {
      return false;
    }
    return reason != ContractRefusalReason.other || note.trim().isNotEmpty;
  }

  @override
  List<Object?> get props => [status, reason, note, failure, contract];
}

class ContractRefusalCubit extends Cubit<ContractRefusalState> {
  ContractRefusalCubit({
    required this.contractToken,
    required this.refuseContract,
  }) : super(const ContractRefusalState());

  final String contractToken;

  final RefuseContract refuseContract;

  void chooseReason(ContractRefusalReason reason) =>
      edit(reason: reason, note: state.note);

  void changeNote(String note) => edit(reason: state.reason, note: note);

  // An edit clears note or reason validation errors, while keeping service
  // errors that are about the request rather than the current selection.
  void edit({required ContractRefusalReason? reason, required String note}) {
    if (state.isSending) return;
    final clearsReasonError =
        state.failure == ContractRefusalFailure.reasonNotAllowed &&
        reason != state.reason;
    final failure = isNoteFailure(state.failure) || clearsReasonError
        ? null
        : state.failure;
    emit(
      ContractRefusalState(
        status: failure == null
            ? ContractRefusalStatus.choosing
            : ContractRefusalStatus.failed,
        reason: reason,
        note: note,
        failure: failure,
      ),
    );
  }

  Future<void> send() async {
    final reason = state.reason;
    if (reason == null || !state.canSend) return;
    final built = buildContractRefusal(reason, note: state.note);
    final refusal = built.valueOrNull;
    if (refusal == null) {
      emit(failedWith(built.errorOrNull!));
      return;
    }
    emit(
      ContractRefusalState(
        status: ContractRefusalStatus.sending,
        reason: reason,
        note: state.note,
      ),
    );
    final result = await refuseContract(contractToken, refusal);
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final contract) => ContractRefusalState(
        status: ContractRefusalStatus.refused,
        reason: reason,
        note: state.note,
        contract: contract,
      ),
      Err(error: final failure) => failedWith(failure),
    });
  }

  ContractRefusalState failedWith(ContractRefusalFailure failure) {
    return ContractRefusalState(
      status: ContractRefusalStatus.failed,
      reason: state.reason,
      note: state.note,
      failure: failure,
    );
  }
}

bool isNoteFailure(ContractRefusalFailure? failure) {
  return failure == ContractRefusalFailure.noteRequired ||
      failure == ContractRefusalFailure.noteTooLong;
}

ContractRefusalOutcome? refusalOutcomeOf(ContractRefusalState state) {
  if (state.status == ContractRefusalStatus.refused) {
    return ContractRefusalOutcome(
      ContractRefusalExit.refused,
      contract: state.contract,
    );
  }
  if (state.status != ContractRefusalStatus.failed) return null;
  return switch (state.failure) {
    ContractRefusalFailure.alreadySigned => const ContractRefusalOutcome(
      ContractRefusalExit.alreadySigned,
    ),
    ContractRefusalFailure.notAwaiting => const ContractRefusalOutcome(
      ContractRefusalExit.notAwaiting,
    ),
    ContractRefusalFailure.disabled => const ContractRefusalOutcome(
      ContractRefusalExit.disabled,
    ),
    ContractRefusalFailure.notFound || ContractRefusalFailure.forbidden =>
      const ContractRefusalOutcome(ContractRefusalExit.unavailable),
    _ => null,
  };
}
