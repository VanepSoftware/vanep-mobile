import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/browser/in_app_browser_opener.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_signature_link.dart';

enum ContractSigningStatus { idle, loading, opened, failed }

// What a failed request means on screen (D3).
enum ContractSigningIssue {
  notSent,
  disabled,
  alreadySigned,
  contractChanged,
  noConnection,
  notOpened,
  unexpected,
}

// What the review tells the contract detail when it closes by itself (D3).
enum ContractReviewExit { signingOpened, contractChanged, alreadySigned }

class ContractSigningState extends Equatable {
  const ContractSigningState({
    this.status = ContractSigningStatus.idle,
    this.issue,
    this.attempt = 0,
  });

  final ContractSigningStatus status;

  final ContractSigningIssue? issue;

  // Counts the requests, so that opening the page twice is two events.
  final int attempt;

  @override
  List<Object?> get props => [status, issue, attempt];
}

// Asks for the address of the signing page on every tap, because the turn
// may have changed, and opens it without keeping it (D4).
class ContractSigningCubit extends Cubit<ContractSigningState> {
  ContractSigningCubit({
    required this.contractToken,
    required this.findSignatureLink,
    required this.browser,
    this.canRequestSignatureLink = true,
  }) : super(const ContractSigningState());

  final String contractToken;

  final FindSignatureLink findSignatureLink;

  final InAppBrowserOpener browser;

  final bool canRequestSignatureLink;

  Future<void> requestSignature() async {
    if (!canRequestSignatureLink ||
        state.status == ContractSigningStatus.loading) {
      return;
    }
    final attempt = state.attempt + 1;
    emit(
      ContractSigningState(
        status: ContractSigningStatus.loading,
        attempt: attempt,
      ),
    );
    final result = await findSignatureLink(contractToken);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final link):
        final opened = await browser.open(link.url);
        if (isClosed) return;
        emit(
          opened
              ? ContractSigningState(
                  status: ContractSigningStatus.opened,
                  attempt: attempt,
                )
              : ContractSigningState(
                  status: ContractSigningStatus.failed,
                  issue: ContractSigningIssue.notOpened,
                  attempt: attempt,
                ),
        );
      case Err(error: final failure):
        emit(
          ContractSigningState(
            status: ContractSigningStatus.failed,
            issue: signingIssueOf(failure),
            attempt: attempt,
          ),
        );
    }
  }
}

ContractSigningIssue signingIssueOf(SignatureLinkFailure failure) {
  return switch (failure) {
    SignatureLinkFailure.notSent => ContractSigningIssue.notSent,
    SignatureLinkFailure.disabled => ContractSigningIssue.disabled,
    SignatureLinkFailure.alreadySigned => ContractSigningIssue.alreadySigned,
    SignatureLinkFailure.sendFailed ||
    SignatureLinkFailure.notYourTurn ||
    SignatureLinkFailure.notAwaiting ||
    SignatureLinkFailure.forbidden ||
    SignatureLinkFailure.notFound => ContractSigningIssue.contractChanged,
    SignatureLinkFailure.network => ContractSigningIssue.noConnection,
    SignatureLinkFailure.unexpected => ContractSigningIssue.unexpected,
  };
}

// A review that asked for the link closes when the answer changes what the
// detail shows, and stays open (with its notice) otherwise.
ContractReviewExit? reviewExitOf(ContractSigningState state) {
  if (state.status == ContractSigningStatus.opened) {
    return ContractReviewExit.signingOpened;
  }
  return switch (state.issue) {
    ContractSigningIssue.contractChanged ||
    ContractSigningIssue.disabled => ContractReviewExit.contractChanged,
    ContractSigningIssue.alreadySigned => ContractReviewExit.alreadySigned,
    _ => null,
  };
}
