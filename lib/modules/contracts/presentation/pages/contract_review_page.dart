import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_checkbox_tile.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_view.dart';

class ContractReviewActions {
  const ContractReviewActions({required this.onOpenClauses});

  final VoidCallback onOpenClauses;
}

// The review sits on top of the detail, which owns what the signature shows:
// it reads the phase from the detail's cubit and closes with a
// ContractReviewExit when the answer of the link ends the review (D3).
class ContractReviewPage extends StatelessWidget {
  const ContractReviewPage({
    required this.actions,
    this.viewer = ContractViewer.client,
    this.pagesBuilder = pdfrxPages,
    super.key,
  });

  final ContractReviewActions actions;
  final ContractViewer viewer;
  final PdfPagesBuilder pagesBuilder;

  // The detail underneath learns what the answer means for the signature;
  // the review only closes or says what went wrong.
  void onSigningChanged(BuildContext context, ContractSigningState state) {
    final l10n = AppLocalizations.of(context)!;
    final signing = context.read<ContractSigningCubit>();
    if (state.status == ContractSigningStatus.loading) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      return;
    }
    final exit = reviewExitOf(state);
    if (exit != null) {
      closeReview(context, exit);
      return;
    }
    switch (state.issue) {
      case ContractSigningIssue.noConnection:
        VanepFeedback.showInfoWithAction(
          context,
          l10n.contractSigningNoConnection,
          actionLabel: l10n.contractSigningRetry,
          onAction: () {
            if (!signing.isClosed) signing.requestSignature();
          },
        );
      case ContractSigningIssue.notOpened:
        VanepFeedback.showError(context, l10n.contractSigningNotOpened);
      case ContractSigningIssue.unexpected:
        VanepFeedback.showError(context, l10n.contractSigningError);
      case _:
        break;
    }
  }

  // The clauses may be open on top of the review: it is the review that
  // closes, not the page on top.
  void closeReview(BuildContext context, ContractReviewExit exit) {
    final route = ModalRoute.of(context);
    if (route == null) return;
    final navigator = Navigator.of(context);
    if (route.isCurrent) {
      navigator.pop(exit);
    } else {
      navigator.removeRoute(route, exit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final review = context.read<ContractReviewCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<ContractSigningCubit, ContractSigningState>(
          listenWhen: (previous, current) => previous != current,
          listener: onSigningChanged,
        ),
        BlocListener<ContractDetailCubit, ContractDetailState>(
          listenWhen: (previous, current) =>
              hasSignatureSendFailed(current.contract?.signature) ||
              current.signingPhase == ContractSigningPhase.signingUnavailable,
          listener: (context, _) =>
              closeReview(context, ContractReviewExit.contractChanged),
        ),
      ],
      child: Scaffold(
        backgroundColor: context.palette.surface,
        appBar: VanepAppBar(title: l10n.contractReviewTitle),
        body: SafeArea(
          child: BlocBuilder<ContractDocumentCubit, ContractDocumentState>(
            builder: (context, state) => ContractDocumentView(
              state: state,
              pagesBuilder: pagesBuilder,
              onPageChanged: review.showPage,
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            decoration: BoxDecoration(
              color: context.palette.card,
              border: Border(top: BorderSide(color: context.palette.divider)),
            ),
            child: BlocBuilder<ContractReviewCubit, ContractReviewState>(
              builder: (context, reviewState) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VanepCheckboxTile(
                    label: l10n.contractReviewAgree,
                    linkText: l10n.contractReviewAgreeLink,
                    onLinkTap: actions.onOpenClauses,
                    hint: reviewState.hasReadToEnd
                        ? null
                        : l10n.contractReviewHint,
                    value: reviewState.hasAgreed,
                    onChanged: reviewState.hasReadToEnd
                        ? review.changeAgreed
                        : null,
                  ),
                  const SizedBox(height: 8),
                  ContractReviewSigning(
                    viewer: viewer,
                    canSign: reviewState.canSign,
                    hasAgreed: reviewState.hasAgreed,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ContractReviewSigning extends StatelessWidget {
  const ContractReviewSigning({
    required this.viewer,
    required this.canSign,
    this.hasAgreed = false,
    super.key,
  });

  final ContractViewer viewer;
  final bool canSign;
  // The note about the signing service only makes sense once the terms are
  // accepted: before that there is nothing to open.
  final bool hasAgreed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final phase = context.select<ContractDetailCubit, ContractSigningPhase>(
      (cubit) => cubit.state.signingPhase,
    );
    final isLoading = context.select<ContractSigningCubit, bool>(
      (cubit) => cubit.state.status == ContractSigningStatus.loading,
    );
    final isPreparing =
        phase == ContractSigningPhase.preparing ||
        phase == ContractSigningPhase.preparingSlow;
    final showsNotice = hasAgreed || isPreparing;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showsNotice) ...[
          ContractReviewSigningNotice(phase: phase),
          const SizedBox(height: 10),
        ],
        if (isPreparing)
          VanepPrimaryButton(
            label: l10n.contractPreparingButton,
            onPressed: null,
            neutralWhenDisabled: true,
            leading: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.palette.disabledText,
            ),
          )
        else
          VanepPrimaryButton(
            label: l10n.contractReviewSign,
            leadingIcon: Icons.draw_outlined,
            isLoading: isLoading,
            onPressed: canSign
                ? context.read<ContractSigningCubit>().requestSignature
                : null,
          ),
      ],
    );
  }
}

class ContractReviewSigningNotice extends StatelessWidget {
  const ContractReviewSigningNotice({required this.phase, super.key});

  final ContractSigningPhase phase;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (phase) {
      ContractSigningPhase.preparing => VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        title: l10n.contractPreparingTitle,
        message: l10n.contractPreparingMessage,
      ),
      ContractSigningPhase.preparingSlow => VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        icon: Icons.schedule,
        title: l10n.contractPreparingSlowTitle,
        message: l10n.contractPreparingSlowMessage,
        actionLabel: l10n.contractDocumentRefresh,
        actionIcon: Icons.refresh,
        onAction: context.read<ContractDetailCubit>().refresh,
      ),
      _ => VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        icon: Icons.verified_user_outlined,
        message: l10n.contractSigningServiceNote,
      ),
    };
  }
}
