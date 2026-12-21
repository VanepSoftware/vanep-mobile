import 'dart:async';

import 'package:material_ui/material_ui.dart';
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
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_blocked_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_cancelled_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_student_rows.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signed_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_blocked_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_cancelled_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_signature_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_signed_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_outcome_widgets.dart';

const double contractSectionSpacing = 20;

class ContractDetailActions {
  const ContractDetailActions({
    required this.onOpenClauses,
    required this.onOpenPdf,
    required this.onReview,
    required this.onRefuse,
    required this.onTalkToDriver,
    required this.onSeeVanStudents,
    required this.onCancelledAction,
    required this.onOpenReadOnlyContract,
    required this.onOpenPersonalData,
    required this.onTalkToVanep,
    required this.onOpenTodayRoute,
    required this.onRequestQuote,
  });

  final void Function(ContractSummary summary) onOpenClauses;
  // The signed version opens the signed PDF, and null the original one.
  final void Function(Contract contract, String? signedVersion) onOpenPdf;
  final void Function(Contract contract, ContractSummary summary) onReview;
  final Future<ContractRefusalOutcome?> Function(Contract contract) onRefuse;
  final void Function(Contract contract) onTalkToDriver;
  final void Function(Contract contract) onSeeVanStudents;
  final void Function(Contract contract, ContractCancelledAction action)
  onCancelledAction;
  final VoidCallback onOpenReadOnlyContract;
  final VoidCallback onOpenPersonalData;
  final VoidCallback onTalkToVanep;
  // The route of the day is on the Início tab of each side.
  final VoidCallback onOpenTodayRoute;
  final void Function(Contract contract) onRequestQuote;
}

class ContractDetailPage extends StatelessWidget {
  const ContractDetailPage({
    required this.viewer,
    required this.actions,
    this.clock = DateTime.now,
    super.key,
  });

  final ContractViewer viewer;
  final ContractDetailActions actions;
  // Where the contract is in its term depends on today.
  final DateTime Function() clock;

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
    }
  }

  void onSignedAction(Contract contract, ContractSignedAction action) {
    switch (action) {
      case ContractSignedAction.talkToDriver:
        actions.onTalkToDriver(contract);
      case ContractSignedAction.seeVanStudents:
        actions.onSeeVanStudents(contract);
    }
  }

  void onTermAction(Contract contract, ContractTermAction action) {
    switch (action) {
      case ContractTermAction.followTodayRoute ||
          ContractTermAction.seeTodayRoute:
        actions.onOpenTodayRoute();
      case ContractTermAction.requestQuote:
        actions.onRequestQuote(contract);
      case ContractTermAction.talkToDriver:
        actions.onTalkToDriver(contract);
    }
  }

  void onBlockedAction(BuildContext context, ContractBlockedAction action) {
    switch (action) {
      case ContractBlockedAction.openPersonalData:
        actions.onOpenPersonalData();
      case ContractBlockedAction.talkToVanep:
        actions.onTalkToVanep();
      case ContractBlockedAction.refresh:
        context.read<ContractDetailCubit>().refresh();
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
          final cancelled =
              contract == null || state.status != ContractDetailStatus.ready
              ? null
              : contractCancelledViewOf(
                  l10n,
                  contract: contract,
                  summary: summary,
                  viewer: viewer,
                );
          if (contract != null && cancelled != null) {
            return Scaffold(
              backgroundColor: context.palette.surface,
              appBar: VanepAppBar(
                leading: const CloseButton(),
                backgroundColor: context.palette.surface,
              ),
              body: ContractCancelledBody(view: cancelled),
              bottomNavigationBar: ContractCancelledFooter(
                actions: cancelled.actions,
                onAction: (action) =>
                    actions.onCancelledAction(contract, action),
              ),
            );
          }
          final now = clock();
          final view = contract == null
              ? null
              : buildContractDetailView(
                  l10n,
                  contract: contract,
                  summary: summary,
                  viewer: viewer,
                  now: now,
                  isDocumentSlow: state.isDocumentSlow,
                  signingPhase: state.signingPhase,
                  hasTriedSigning: state.hasTriedSigning,
                );
          final blocked =
              contract == null ||
                  view == null ||
                  state.status != ContractDetailStatus.ready
              ? null
              : contractBlockedViewOf(
                  l10n,
                  contract: contract,
                  viewer: viewer,
                  signingPhase: state.signingPhase,
                );
          if (contract != null && view != null && blocked != null) {
            return ContractDocumentLifecycle(
              child: Scaffold(
                backgroundColor: context.palette.surface,
                appBar: VanepAppBar(
                  leading: const CloseButton(),
                  backgroundColor: context.palette.surface,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: l10n.contractDocumentRefresh,
                      onPressed: state.isRefreshing ? null : cubit.refresh,
                    ),
                  ],
                ),
                body: RefreshIndicator(
                  color: context.palette.action,
                  onRefresh: cubit.refresh,
                  child: ContractBlockedBody(
                    view: blocked,
                    onViewContract: actions.onOpenReadOnlyContract,
                    onRefuse: blocked.showsRefuse
                        ? () => refuse(context, contract)
                        : null,
                  ),
                ),
                bottomNavigationBar: ContractBlockedFooter(
                  actions: blocked.actions,
                  isRefreshing: state.isRefreshing,
                  onAction: (action) => onBlockedAction(context, action),
                ),
              ),
            );
          }
          final signed =
              contract == null ||
                  view == null ||
                  state.status != ContractDetailStatus.ready
              ? null
              : contractSignedViewOf(
                  l10n,
                  signatureView: view.signatureView,
                  contract: contract,
                  summary: summary,
                  viewer: viewer,
                  today: now,
                );
          if (contract != null && signed != null) {
            return Scaffold(
              backgroundColor: context.palette.surface,
              appBar: VanepAppBar(
                leading: const CloseButton(),
                backgroundColor: context.palette.surface,
              ),
              body: ContractSignedBody(
                view: signed,
                onOpenPdf: () =>
                    actions.onOpenPdf(contract, signed.signedPdfVersion),
              ),
              bottomNavigationBar: ContractSignedFooter(
                primaryAction: signed.primaryAction,
                onAction: (action) => onSignedAction(contract, action),
                onViewFullContract: actions.onOpenReadOnlyContract,
              ),
            );
          }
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
                      onOpenPdf: () =>
                          actions.onOpenPdf(contract, view.signedPdfVersion),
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
                  : documentFooter != null
                  ? ContractDocumentFooter(footer: documentFooter)
                  : view != null &&
                        contract != null &&
                        state.status == ContractDetailStatus.ready &&
                        view.termActions.isNotEmpty
                  ? ContractActionFooter(
                      actions: [
                        for (final action in view.termActions)
                          ContractFooterAction(
                            label: labelOfTermAction(l10n, action),
                            icon: iconOfTermAction(action),
                            onPressed: () => onTermAction(contract, action),
                          ),
                      ],
                    )
                  : null,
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
    this.showStatus = true,
    super.key,
  });

  final ContractDetailView view;
  final VoidCallback? onOpenClauses;
  final VoidCallback onOpenPdf;
  final VoidCallback? onRefuse;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onRefuse = this.onRefuse;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        if (showStatus) ...[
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
        if (view.students.isNotEmpty) ...[
          const SizedBox(height: contractSectionSpacing),
          ContractStudentsSection(students: view.students),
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
        if (onOpenClauses != null || view.hasDocument) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepMenuCard(
            items: [
              if (onOpenClauses case final onOpenClauses?)
                VanepMenuItem(
                  label: l10n.contractClausesRow,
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
        ],
        if (view.endedNotice case final notice?) ...[
          const SizedBox(height: contractSectionSpacing),
          VanepInlineNote(text: notice, icon: Icons.info_outline),
        ],
        if (view.signatureNote case final note?) ...[
          const SizedBox(height: contractSectionSpacing),
          ContractSignatureNote(note: note),
        ],
        if (showStatus && view.showsAmendmentNote) ...[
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
    final palette = context.palette;
    final (icon, color, surface) = switch (view.statusTone) {
      _ when view.showsSignatureIcon => (
        Icons.draw_outlined,
        palette.warningText,
        palette.warningSurface,
      ),
      _ when view.phase == ContractPhase.ended => (
        Icons.event_available_outlined,
        palette.textSecondary,
        palette.avatarGraySurface,
      ),
      ContractStatusTone.positive
          when view.phase == ContractPhase.startsToday ||
              view.phase == ContractPhase.inForce =>
        (
          Icons.directions_bus_outlined,
          palette.success,
          palette.successSurface,
        ),
      ContractStatusTone.positive => (
        Icons.check_rounded,
        palette.success,
        palette.successSurface,
      ),
      ContractStatusTone.attention => (
        Icons.pause_rounded,
        palette.warningText,
        palette.warningSurface,
      ),
      ContractStatusTone.negative => (
        Icons.close_rounded,
        palette.dangerText,
        palette.dangerSurface,
      ),
      ContractStatusTone.neutral => (
        Icons.flag_outlined,
        palette.textSecondary,
        palette.avatarGraySurface,
      ),
    };
    return VanepCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
            child: SizedBox.square(
              dimension: 36,
              child: Icon(icon, size: 20, color: color),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(view.statusLine, style: context.typography.sectionTitle),
                if (statusHint != null) ...[
                  const SizedBox(height: 2),
                  Text(statusHint, style: context.typography.cardSubtitle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ContractStudentsSection extends StatelessWidget {
  const ContractStudentsSection({required this.students, super.key});

  final List<ContractStudentRow> students;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepStudentsSection(
      title: students.length == 1
          ? l10n.contractRowStudent
          : l10n.contractRowStudents,
      items: [
        for (final student in students)
          studentMenuItem(
            name: student.name,
            seed: student.dependentToken,
            subtitle: student.ageLabel,
            onTap: () => openStudentDetail(
              context,
              title: student.detailTitle,
              caption: student.detailCaption,
              content: student.detail,
            ),
          ),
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

class ContractReadOnlyPage extends StatelessWidget {
  const ContractReadOnlyPage({
    required this.viewer,
    required this.onOpenClauses,
    required this.onOpenPdf,
    super.key,
  });

  final ContractViewer viewer;
  final void Function(ContractSummary summary) onOpenClauses;
  final void Function(Contract contract, String? signedVersion) onOpenPdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<ContractDetailCubit, ContractDetailState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == ContractDetailStatus.unavailable) {
          Navigator.of(context).pop();
        }
      },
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
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(title: l10n.contractDetailTitle),
          body: contract == null || view == null
              ? Center(
                  child: CircularProgressIndicator(
                    color: context.palette.action,
                  ),
                )
              : ContractDetailBody(
                  view: view,
                  showStatus: false,
                  onOpenClauses: summary == null
                      ? null
                      : () => onOpenClauses(summary),
                  onOpenPdf: () => onOpenPdf(contract, view.signedPdfVersion),
                ),
        );
      },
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

String labelOfTermAction(AppLocalizations l10n, ContractTermAction action) {
  return switch (action) {
    ContractTermAction.followTodayRoute => l10n.contractFollowTodayRoute,
    ContractTermAction.seeTodayRoute => l10n.contractSeeTodayRoute,
    ContractTermAction.requestQuote => l10n.contractRequestNewQuote,
    ContractTermAction.talkToDriver => l10n.contractTalkToDriver,
  };
}

IconData iconOfTermAction(ContractTermAction action) {
  return switch (action) {
    ContractTermAction.followTodayRoute ||
    ContractTermAction.seeTodayRoute => Icons.route_outlined,
    ContractTermAction.requestQuote => Icons.request_quote_outlined,
    ContractTermAction.talkToDriver => Icons.chat_bubble_outline,
  };
}
