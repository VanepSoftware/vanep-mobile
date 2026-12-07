import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_schedule_table.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_signature_widgets.dart';

const double contractSectionSpacing = 20;

class ContractDetailActions {
  const ContractDetailActions({
    required this.onOpenClauses,
    required this.onOpenPdf,
    required this.onReview,
    required this.onRefuse,
    required this.onTalkToDriver,
    required this.onSeeVanStudents,
  });

  final void Function(ContractSummary summary) onOpenClauses;
  final void Function(Contract contract, ContractDetailView view) onOpenPdf;
  final void Function(Contract contract, ContractSummary summary) onReview;
  final Future<ContractRefusalOutcome?> Function(Contract contract) onRefuse;
  final void Function(Contract contract) onTalkToDriver;
  final void Function(Contract contract) onSeeVanStudents;
}

class ContractDetailPage extends StatelessWidget {
  const ContractDetailPage({
    required this.viewer,
    required this.actions,
    super.key,
  });

  final ContractViewer viewer;
  final ContractDetailActions actions;

  void onStateChanged(BuildContext context, ContractDetailState state) {
    if (state.status != ContractDetailStatus.unavailable) return;
    VanepFeedback.showError(
      context,
      AppLocalizations.of(context)!.contractUnavailable,
    );
    Navigator.of(context).pop();
  }

  // The review, when it is on top, closes itself and says what went wrong
  // there; the detail learns what the answer means for the signature.
  void onSigningChanged(BuildContext context, ContractSigningState state) {
    final l10n = AppLocalizations.of(context)!;
    final detail = context.read<ContractDetailCubit>();
    final signing = context.read<ContractSigningCubit>();
    final isOnTop = ModalRoute.of(context)?.isCurrent ?? true;
    if (state.status == ContractSigningStatus.loading) {
      if (isOnTop) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      return;
    }
    if (state.status == ContractSigningStatus.opened) {
      detail.startConfirming();
      return;
    }
    switch (state.issue) {
      case ContractSigningIssue.notSent || ContractSigningIssue.disabled:
        detail.learnFromSigning(state.issue!);
      case ContractSigningIssue.contractChanged:
        detail.refresh();
      case ContractSigningIssue.alreadySigned:
        detail.refresh();
        VanepFeedback.showInfo(context, l10n.contractAlreadySigned);
      case ContractSigningIssue.noConnection when isOnTop:
        VanepFeedback.showInfoWithAction(
          context,
          l10n.contractSigningNoConnection,
          actionLabel: l10n.contractSigningRetry,
          onAction: () {
            if (!signing.isClosed) signing.requestSignature();
          },
        );
      case ContractSigningIssue.notOpened when isOnTop:
        VanepFeedback.showError(context, l10n.contractSigningNotOpened);
      case ContractSigningIssue.unexpected when isOnTop:
        VanepFeedback.showError(context, l10n.contractSigningError);
      case _:
        break;
    }
  }

  // The sheet hands back how it closed, and the detail follows it (D3).
  Future<void> refuse(BuildContext context, Contract contract) async {
    final outcome = await actions.onRefuse(contract);
    if (outcome == null || !context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final detail = context.read<ContractDetailCubit>();
    switch (outcome.exit) {
      case ContractRefusalExit.refused:
        final refused = outcome.contract;
        if (refused == null) {
          unawaited(detail.refresh());
        } else {
          unawaited(detail.showContract(refused));
        }
      case ContractRefusalExit.alreadySigned:
        unawaited(detail.refresh());
        VanepFeedback.showInfo(context, l10n.contractRefusalAlreadySigned);
      case ContractRefusalExit.notAwaiting:
        unawaited(detail.refresh());
        VanepFeedback.showInfo(context, l10n.contractRefusalNotAwaiting);
      case ContractRefusalExit.disabled:
        unawaited(detail.refresh());
        VanepFeedback.showInfo(context, l10n.contractRefusalDisabled);
      case ContractRefusalExit.unavailable:
        unawaited(detail.refresh());
    }
  }

  void onSignatureAction(
    BuildContext context,
    ContractSignatureAction action, {
    required Contract contract,
    required ContractSummary? summary,
    required ContractDetailView view,
  }) {
    switch (action) {
      case ContractSignatureAction.review when summary != null:
        actions.onReview(contract, summary);
      case ContractSignatureAction.review:
        break;
      case ContractSignatureAction.reopenSigning:
        context.read<ContractSigningCubit>().requestSignature();
      case ContractSignatureAction.refresh:
        context.read<ContractDetailCubit>().refresh();
      case ContractSignatureAction.talkToDriver:
        actions.onTalkToDriver(contract);
      case ContractSignatureAction.seeVanStudents:
        actions.onSeeVanStudents(contract);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ContractDetailCubit>();
    return BlocListener<ContractSigningCubit, ContractSigningState>(
      listenWhen: (previous, current) => previous != current,
      listener: onSigningChanged,
      child: BlocConsumer<ContractDetailCubit, ContractDetailState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: onStateChanged,
        builder: (context, state) {
          final contract = state.contract;
          final summary = state.summary;
          final view = contract == null
              ? null
              : buildContractDetailView(
                  l10n,
                  contract: contract,
                  summary: summary,
                  viewer: viewer,
                  now: DateTime.now(),
                  isDocumentSlow: state.isDocumentSlow,
                  signingPhase: state.signingPhase,
                  hasTriedSigning: state.hasTriedSigning,
                );
          final documentFooter = view?.documentFooter;
          final hasSignatureView =
              view != null && view.signatureView != ContractSignatureView.none;
          final signatureFooter = view?.signatureFooter;
          final hasSignatureButtons =
              signatureFooter != null &&
              (signatureFooter.primary != null ||
                  signatureFooter.secondary != null);
          // A contract without a signature is never refused in the app.
          final showsRefusal = view?.showsRefusal ?? false;
          return ContractDocumentLifecycle(
            child: Scaffold(
              backgroundColor: context.palette.surface,
              appBar: VanepAppBar(title: l10n.contractDetailTitle),
              body: switch (state.status) {
                ContractDetailStatus.ready
                    when view != null && contract != null =>
                  RefreshIndicator(
                    color: context.palette.action,
                    onRefresh: cubit.refresh,
                    child: ContractDetailBody(
                      view: view,
                      onOpenClauses: summary == null
                          ? null
                          : () => actions.onOpenClauses(summary),
                      onOpenPdf: () => actions.onOpenPdf(contract, view),
                      onRefuse: showsRefusal
                          ? () => refuse(context, contract)
                          : null,
                    ),
                  ),
                ContractDetailStatus.failed => VanepErrorView(
                  message: l10n.contractLoadError,
                  retryLabel: l10n.contractRetry,
                  onRetry: cubit.load,
                ),
                _ => Center(
                  child: CircularProgressIndicator(
                    color: context.palette.action,
                  ),
                ),
              },
              bottomNavigationBar:
                  hasSignatureView &&
                      contract != null &&
                      state.status == ContractDetailStatus.ready
                  ? !hasSignatureButtons
                        ? null
                        : BlocSelector<
                            ContractSigningCubit,
                            ContractSigningState,
                            bool
                          >(
                            selector: (signing) =>
                                signing.status == ContractSigningStatus.loading,
                            builder: (context, isOpening) =>
                                ContractSignatureFooter(
                                  footer: signatureFooter,
                                  isOpening: isOpening,
                                  onAction: (action) => onSignatureAction(
                                    context,
                                    action,
                                    contract: contract,
                                    summary: summary,
                                    view: view,
                                  ),
                                ),
                          )
                  : view != null &&
                        contract != null &&
                        summary != null &&
                        view.showsSignActions
                  ? ContractSignFooter(
                      onReview: () => actions.onReview(contract, summary),
                    )
                  : documentFooter == null
                  ? null
                  : ContractDocumentFooter(footer: documentFooter),
            ),
          );
        },
      ),
    );
  }
}

class ContractDetailBody extends StatelessWidget {
  const ContractDetailBody({
    required this.view,
    required this.onOpenClauses,
    required this.onOpenPdf,
    this.onRefuse,
    super.key,
  });

  final ContractDetailView view;
  final VoidCallback? onOpenClauses;
  final VoidCallback onOpenPdf;
  final VoidCallback? onRefuse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onRefuse = this.onRefuse;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        if (view.documentNotice case final notice?) ...[
          ContractDocumentNotice(document: view.documentView, notice: notice),
          const SizedBox(height: contractSectionSpacing),
        ],
        if (view.signatureCard case final card?) ...[
          ContractSignatureCard(card: card),
          const SizedBox(height: contractSectionSpacing),
        ] else if (view.showsStatusLine) ...[
          ContractStatusCard(view: view),
          const SizedBox(height: contractSectionSpacing),
        ],
        if (view.signatureLines.isNotEmpty) ...[
          ContractSignatureLines(lines: view.signatureLines),
          const SizedBox(height: contractSectionSpacing),
        ],
        VanepSection(
          title: l10n.contractSummaryTitle,
          child: VanepCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(view.totalAmount, style: context.typography.heading),
                Text(
                  view.installmentsLine,
                  style: context.typography.cardSubtitle,
                ),
                Divider(height: 24, color: context.palette.divider),
                for (final row in view.summaryRows)
                  VanepInfoRow(label: row.label, values: row.values),
              ],
            ),
          ),
        ),
        if (view.studentCards.isNotEmpty) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepSection(
            title: view.studentCards.length == 1
                ? l10n.contractRowStudent
                : l10n.contractRowStudents,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, student) in view.studentCards.indexed) ...[
                  if (index > 0) const SizedBox(height: 10),
                  ContractStudentCardView(student: student),
                ],
              ],
            ),
          ),
        ],
        if (view.studentLines.isNotEmpty) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepSection(
            title: l10n.contractRowStudents,
            child: VanepCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, student) in view.studentLines.indexed) ...[
                    if (index > 0)
                      Divider(height: 32, color: context.palette.divider),
                    ContractStudentRow(student: student),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (view.boardingRows.isNotEmpty) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepSection(
            title: l10n.contractBoardingTitle,
            child: VanepCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final row in view.boardingRows)
                    VanepInfoRow(label: row.label, values: row.values),
                  if (view.boardingNote case final note?) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: context.palette.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            note,
                            style: context.typography.cardSubtitle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (view.signatureLines.isEmpty) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepSection(
            title: l10n.contractPartiesTitle,
            child: VanepCard(
              child: Column(
                children: [
                  for (final (index, party) in view.parties.indexed) ...[
                    if (index > 0)
                      Divider(height: 12, color: context.palette.divider),
                    ContractPartyRow(party: party),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: contractSectionSpacing),
        VanepMenuCard(
          items: [
            if (onOpenClauses case final onOpenClauses?)
              VanepMenuItem(
                label: l10n.contractClausesRow,
                subtitle: view.clausesHint,
                icon: Icons.format_list_bulleted,
                onTap: onOpenClauses,
              ),
            if (view.hasDocument)
              VanepMenuItem(
                label: view.pdfLabel,
                icon: Icons.picture_as_pdf_outlined,
                enabled: view.opensPdf,
                subtitle: view.pdfStateHint ?? view.pdfHint,
                onTap: view.opensPdf ? onOpenPdf : null,
              ),
          ],
        ),
        if (view.signatureNote case final note?) ...[
          const SizedBox(height: contractSectionSpacing),
          ContractSignatureNote(note: note),
        ],
        if (view.showsAmendmentNote) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepInlineNote(
            text: l10n.contractAmendmentNote,
            icon: Icons.edit_note,
          ),
        ],
        if (onRefuse != null) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepSecondaryButton(
            label: l10n.contractRefuse,
            isDestructive: true,
            onPressed: onRefuse,
          ),
        ],
      ],
    );
  }
}

class ContractStatusCard extends StatelessWidget {
  const ContractStatusCard({required this.view, super.key});

  final ContractDetailView view;

  @override
  Widget build(BuildContext context) {
    final statusHint = view.statusHint;
    if (view.showsWaitingIcon) {
      return VanepNoticeBanner(
        icon: Icons.hourglass_top,
        title: view.statusLine,
        message: statusHint,
      );
    }
    final icon = view.showsSignatureIcon ? Icons.draw_outlined : null;
    return VanepCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22, color: context.palette.warning),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(view.statusLine, style: context.typography.sectionTitle),
                if (statusHint != null)
                  Text(statusHint, style: context.typography.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ContractStudentCardView extends StatelessWidget {
  const ContractStudentCardView({required this.student, super.key});

  final ContractStudentCard student;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              VanepInitialAvatar(name: student.name, seed: student.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.name, style: context.typography.cardTitle),
                    Text(
                      student.subtitle,
                      style: context.typography.cardSubtitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: 24, color: context.palette.divider),
          for (final row in student.rows)
            VanepInfoRow(label: row.label, values: row.values),
          const SizedBox(height: 12),
          ContractScheduleTable(days: student.scheduleDays),
        ],
      ),
    );
  }
}

class ContractStudentRow extends StatelessWidget {
  const ContractStudentRow({required this.student, super.key});

  final ContractStudentLine student;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(student.title, style: context.typography.cardTitle),
        const SizedBox(height: 12),
        ContractScheduleTable(days: student.scheduleDays),
      ],
    );
  }
}

class ContractPartyRow extends StatelessWidget {
  const ContractPartyRow({required this.party, super.key});

  final ContractParty party;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          VanepInitialAvatar(name: party.name, seed: party.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(party.name, style: context.typography.cardTitle),
                Text(party.role, style: context.typography.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ContractSignFooter extends StatelessWidget {
  const ContractSignFooter({required this.onReview, super.key});

  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepBottomBar(
      child: VanepPrimaryButton(
        label: l10n.contractReviewAndSign,
        onPressed: onReview,
      ),
    );
  }
}
