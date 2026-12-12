import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';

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

// About 5 min: on iOS the signing page opens over the app, which keeps
// reading while the person signs (D6).
const contractConfirmingPollDelays = [
  Duration(seconds: 2),
  Duration(seconds: 3),
  Duration(seconds: 5),
  Duration(seconds: 5),
  Duration(seconds: 10),
  Duration(seconds: 10),
  Duration(seconds: 15),
  Duration(seconds: 15),
  Duration(seconds: 15),
  Duration(seconds: 30),
  Duration(seconds: 30),
  Duration(seconds: 30),
  Duration(seconds: 45),
  Duration(seconds: 45),
  Duration(seconds: 60),
];

// The back finishes alone about a minute after the last signature and sweeps
// missed deadlines every minute, so a few late reads are enough (D7).
const contractFinishingPollDelays = [
  Duration(seconds: 30),
  Duration(seconds: 30),
  Duration(seconds: 30),
  Duration(seconds: 60),
];

const contractDeadlinePassedPollDelays = [
  Duration(seconds: 30),
  Duration(seconds: 30),
  Duration(seconds: 60),
];

// One reason at a time, the first of this order that applies (D7).
enum ContractPollReason {
  document,
  confirming,
  preparing,
  finishing,
  deadlinePassed,
}

class ContractPollingSchedules {
  const ContractPollingSchedules({
    this.document = contractDocumentPollDelays,
    this.confirming = contractConfirmingPollDelays,
    this.preparing = contractDocumentPollDelays,
    this.finishing = contractFinishingPollDelays,
    this.deadlinePassed = contractDeadlinePassedPollDelays,
  });

  final List<Duration> document;

  final List<Duration> confirming;

  final List<Duration> preparing;

  final List<Duration> finishing;

  final List<Duration> deadlinePassed;

  List<Duration> of(ContractPollReason reason) {
    return switch (reason) {
      ContractPollReason.document => document,
      ContractPollReason.confirming => confirming,
      ContractPollReason.preparing => preparing,
      ContractPollReason.finishing => finishing,
      ContractPollReason.deadlinePassed => deadlinePassed,
    };
  }
}

class ContractDetailCubit extends Cubit<ContractDetailState> {
  ContractDetailCubit({
    required this.contractToken,
    required this.findContract,
    required this.findContractSummary,
    required this.findSignatureLink,
    this.schedules = const ContractPollingSchedules(),
    DateTime Function()? clock,
    this.canRequestSignatureLink = true,
  }) : clock = clock ?? DateTime.now,
       super(const ContractDetailState());

  final String contractToken;

  final FindContract findContract;

  final FindContractSummary findContractSummary;

  final FindSignatureLink findSignatureLink;

  final ContractPollingSchedules schedules;

  final DateTime Function() clock;

  final bool canRequestSignatureLink;

  ContractPollReason? pollReason;

  int pollsDone = 0;

  Timer? pollTimer;

  bool isPaused = false;

  SignatureStatus? confirmingFrom;

  bool hasAskedForLink = false;

  bool asksForLinkAgain = false;

  bool hasReloadedAfterLink = false;
  int readsStarted = 0;
  int activeRefreshes = 0;

  // The back builds the summary from the contract document, so a contract
  // without one (old or created by the admin) has no summary to ask for.
  Future<void> load() async {
    pollTimer?.cancel();
    pollTimer = null;
    pollReason = null;
    pollsDone = 0;
    confirmingFrom = null;
    hasAskedForLink = false;
    asksForLinkAgain = false;
    hasReloadedAfterLink = false;
    readsStarted++;
    activeRefreshes = 0;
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
    if (summary == null) {
      emit(
        ContractDetailState(status: statusOfFailure(summaryResult.errorOrNull)),
      );
      return;
    }
    emit(
      ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contract,
        summary: summary,
      ),
    );
    await askForLinkIfNotSent();
    follow();
  }

  // Reads the contract again in place (pull to refresh and "Atualizar"),
  // keeping the summary, which does not change with it.
  Future<void> refresh() => readContract(showRefreshing: true);

  Future<void> readContract({required bool showRefreshing}) async {
    if (state.status != ContractDetailStatus.ready) return;
    final wasUnavailable =
        state.signingPhase == ContractSigningPhase.signingUnavailable;
    final read = ++readsStarted;
    if (showRefreshing) {
      activeRefreshes++;
      if (!state.isRefreshing) {
        emit(state.copyWith(isRefreshing: true));
      }
    }
    try {
      final result = await findContract(contractToken);
      if (isClosed || state.status != ContractDetailStatus.ready) return;
      // Reads overlap (timer, resume, pull to refresh): only the latest counts,
      // so an older answer never takes the screen back.
      if (read != readsStarted) return;
      final failure = result.errorOrNull;
      if (statusOfFailure(failure) == ContractDetailStatus.unavailable) {
        becomeUnavailable();
        return;
      }
      final contract = result.valueOrNull;
      if (contract != null) showRead(contract);
      if (wasUnavailable) asksForLinkAgain = true;
      await askForLinkIfNotSent();
      follow();
    } finally {
      if (showRefreshing && activeRefreshes > 0) {
        activeRefreshes--;
        if (activeRefreshes == 0 &&
            !isClosed &&
            state.status == ContractDetailStatus.ready &&
            state.isRefreshing) {
          emit(state.copyWith(isRefreshing: false));
        }
      }
    }
  }

  // The contract an answer of the back already brought (the refusal), shown
  // without another request.
  Future<void> showContract(Contract contract) async {
    if (isClosed || state.status != ContractDetailStatus.ready) return;
    readsStarted++;
    showRead(contract);
    await askForLinkIfNotSent();
    follow();
  }

  void becomeUnavailable() {
    pollTimer?.cancel();
    pollTimer = null;
    pollReason = null;
    emit(const ContractDetailState(status: ContractDetailStatus.unavailable));
  }

  void showRead(Contract contract) {
    emit(
      state.copyWith(
        contract: contract,
        signingPhase: signingPhaseAfter(
          state.signingPhase,
          contract,
          confirmingFrom: confirmingFrom,
        ),
      ),
    );
  }

  // After the signing page opened: reads the contract until its signature
  // status changes, then the screen follows it (D6).
  void startConfirming() {
    final contract = state.contract;
    if (isClosed ||
        state.status != ContractDetailStatus.ready ||
        contract == null) {
      return;
    }
    confirmingFrom = contract.signature?.status;
    pollReason = null;
    emit(
      state.copyWith(
        signingPhase: ContractSigningPhase.confirming,
        hasTriedSigning: true,
      ),
    );
    follow();
  }

  // A tap on "Assinar" can learn first that the contract is not sent yet or
  // that signing is off (D3); the screen shows it as the link above would.
  void learnFromSigning(ContractSigningIssue issue) {
    final isNotSent =
        state.contract?.signature?.status == SignatureStatus.notSent;
    final phase = switch (issue) {
      ContractSigningIssue.notSent when isNotSent =>
        ContractSigningPhase.preparing,
      ContractSigningIssue.disabled => ContractSigningPhase.signingUnavailable,
      _ => null,
    };
    if (phase == null ||
        isClosed ||
        state.status != ContractDetailStatus.ready) {
      return;
    }
    hasAskedForLink = true;
    emit(state.copyWith(signingPhase: phase));
    follow();
  }

  // Before the back sends the contract to the signing service, its status is
  // NOT_SENT both while it is about to and when signing is off: the 409 of
  // the link tells them apart (D5). The address is never opened.
  Future<void> askForLinkIfNotSent() async {
    final contract = state.contract;
    final signature = contract?.signature;
    final isNotSent =
        contract?.status == ContractStatus.awaitingSignatures &&
        signature?.status == SignatureStatus.notSent &&
        contract?.document?.availability == ContractDocumentAvailability.ready;
    if (!canRequestSignatureLink ||
        !isNotSent ||
        (hasAskedForLink && !asksForLinkAgain)) {
      return;
    }
    hasAskedForLink = true;
    asksForLinkAgain = false;
    final failure = (await findSignatureLink(contractToken)).errorOrNull;
    if (isClosed || state.status != ContractDetailStatus.ready) return;
    if (state.contract?.signature?.status != SignatureStatus.notSent) return;
    final preparing = state.signingPhase == ContractSigningPhase.preparingSlow
        ? ContractSigningPhase.preparingSlow
        : ContractSigningPhase.preparing;
    switch (failure) {
      case SignatureLinkFailure.notSent:
        emit(state.copyWith(signingPhase: preparing));
      case SignatureLinkFailure.disabled:
        emit(
          state.copyWith(signingPhase: ContractSigningPhase.signingUnavailable),
        );
      case SignatureLinkFailure.network:
        asksForLinkAgain = true;
        emit(state.copyWith(signingPhase: preparing));
      case _:
        await reloadAfterLink(preparing);
    }
  }

  // Any other answer means the contract changed between the read and the
  // request, so it is read once more and the screen follows the new status.
  Future<void> reloadAfterLink(ContractSigningPhase preparing) async {
    if (hasReloadedAfterLink) {
      emit(state.copyWith(signingPhase: preparing));
      return;
    }
    hasReloadedAfterLink = true;
    final read = ++readsStarted;
    final result = await findContract(contractToken);
    if (isClosed || state.status != ContractDetailStatus.ready) return;
    if (read != readsStarted) return;
    final failure = result.errorOrNull;
    if (statusOfFailure(failure) == ContractDetailStatus.unavailable) {
      becomeUnavailable();
      return;
    }
    if (result.valueOrNull case final contract?) showRead(contract);
    if (state.contract?.signature?.status == SignatureStatus.notSent) {
      emit(state.copyWith(signingPhase: preparing));
    }
  }

  // Schedules the next automatic read for the reason that applies now; once
  // its waits run out, the screen shows what that reason shows when slow.
  void follow() {
    pollTimer?.cancel();
    pollTimer = null;
    if (isClosed) return;
    final reason = pollReasonOf(state, clock());
    if (reason != pollReason) {
      pollReason = reason;
      pollsDone = 0;
    }
    final isDocumentSlow =
        reason == ContractPollReason.document &&
        pollsDone >= schedules.document.length;
    if (isDocumentSlow != state.isDocumentSlow) {
      emit(state.copyWith(isDocumentSlow: isDocumentSlow));
    }
    if (reason == null) return;
    final delays = schedules.of(reason);
    if (pollsDone >= delays.length) {
      runOutOf(reason);
      return;
    }
    if (isPaused) return;
    pollTimer = Timer(delays[pollsDone], () {
      pollsDone++;
      pollTimer = null;
      readContract(showRefreshing: false);
    });
  }

  void runOutOf(ContractPollReason reason) {
    switch (reason) {
      case ContractPollReason.confirming:
        emit(state.copyWith(signingPhase: ContractSigningPhase.confirmMissing));
        follow();
      case ContractPollReason.preparing:
        emit(state.copyWith(signingPhase: ContractSigningPhase.preparingSlow));
      case ContractPollReason.finishing:
        emit(state.copyWith(signingPhase: ContractSigningPhase.finishingSlow));
      case ContractPollReason.document || ContractPollReason.deadlinePassed:
        break;
    }
  }

  void pause() {
    isPaused = true;
    pollTimer?.cancel();
    pollTimer = null;
  }

  // Back in the foreground, a contract with something to wait for is read
  // once and its reads go on; the confirmation starts over, because coming
  // back from the signing page is the moment that matters (D6).
  void resume() {
    if (!isPaused) return;
    isPaused = false;
    if (state.signingPhase == ContractSigningPhase.confirmMissing) {
      emit(state.copyWith(signingPhase: ContractSigningPhase.confirming));
      pollReason = ContractPollReason.confirming;
      pollsDone = 0;
    } else if (pollReason == ContractPollReason.confirming) {
      pollsDone = 0;
    }
    if (pollReason != null || hasSomethingToWaitFor(state.contract)) {
      readContract(showRefreshing: false);
    }
  }

  @override
  Future<void> close() {
    pollTimer?.cancel();
    return super.close();
  }
}

ContractPollReason? pollReasonOf(ContractDetailState state, DateTime now) {
  final contract = state.contract;
  if (state.status != ContractDetailStatus.ready || contract == null) {
    return null;
  }
  final signature = contract.signature;
  final isAwaiting = contract.status == ContractStatus.awaitingSignatures;
  return switch (state.signingPhase) {
    _
        when contract.document?.availability ==
            ContractDocumentAvailability.pending =>
      ContractPollReason.document,
    _ when !isAwaiting => null,
    ContractSigningPhase.confirming => ContractPollReason.confirming,
    ContractSigningPhase.preparing => ContractPollReason.preparing,
    ContractSigningPhase.finishingSlow => null,
    _ when signature?.status == SignatureStatus.finishing =>
      ContractPollReason.finishing,
    _ when signature != null && hasTurnDeadlinePassed(signature, now) =>
      ContractPollReason.deadlinePassed,
    _ => null,
  };
}

// The phase learned from the link or from the confirmation lasts only while
// the signature status it was about stays the same.
ContractSigningPhase signingPhaseAfter(
  ContractSigningPhase phase,
  Contract contract, {
  required SignatureStatus? confirmingFrom,
}) {
  final status = contract.signature?.status;
  return switch (phase) {
    ContractSigningPhase.confirming || ContractSigningPhase.confirmMissing
        when status != confirmingFrom =>
      ContractSigningPhase.none,
    ContractSigningPhase.preparing ||
    ContractSigningPhase.preparingSlow ||
    ContractSigningPhase.signingUnavailable
        when status != SignatureStatus.notSent =>
      ContractSigningPhase.none,
    ContractSigningPhase.finishingSlow
        when status != SignatureStatus.finishing =>
      ContractSigningPhase.none,
    _ => phase,
  };
}

bool hasDocumentToWaitFor(Contract? contract) {
  final document = contract?.document;
  return document != null &&
      document.availability != ContractDocumentAvailability.ready;
}

bool hasSomethingToWaitFor(Contract? contract) {
  if (hasDocumentToWaitFor(contract)) return true;
  if (contract?.status != ContractStatus.awaitingSignatures) return false;
  return switch (contract?.signature?.status) {
    SignatureStatus.notSent ||
    SignatureStatus.awaitingClient ||
    SignatureStatus.awaitingDriver ||
    SignatureStatus.finishing => true,
    _ => false,
  };
}

ContractDetailStatus statusOfFailure(ContractFailure? failure) {
  return switch (failure) {
    ContractFailure.notFound ||
    ContractFailure.forbidden => ContractDetailStatus.unavailable,
    _ => ContractDetailStatus.failed,
  };
}
