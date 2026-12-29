import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_builder.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_detail_skeleton.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_lifecycle.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_page_body.dart';

// What leaves the contract page; signing, refreshing and refusing stay in it.
typedef ContractExitCallback = void Function(
  ContractAction action,
  Contract contract,
  ContractSummary? summary,
);

class ContractDetailPage extends StatelessWidget {
  const ContractDetailPage({
    required this.viewer,
    required this.onExit,
    required this.onRefuse,
    this.buildOtherProposals,
    this.clock = DateTime.now,
    super.key,
  });

  final ContractViewer viewer;
  final ContractExitCallback onExit;
  final Future<ContractRefusalOutcome?> Function(Contract contract) onRefuse;
  // What the students of a refused contract still have, for the client.
  final Widget Function(Contract contract)? buildOtherProposals;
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
    final outcome = await onRefuse(contract);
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

  void runAction(
    BuildContext context,
    ContractAction action,
    Contract contract,
    ContractSummary? summary,
  ) {
    switch (action) {
      case ContractAction.reopenSigning:
        context.read<ContractSigningCubit>().requestSignature();
      case ContractAction.refresh:
        context.read<ContractDetailCubit>().refresh();
      case ContractAction.refuse:
        refuse(context, contract);
      case _:
        onExit(action, contract, summary);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ContractSigningCubit, ContractSigningState>(
      listenWhen: (previous, current) => previous != current,
      listener: onSigningChanged,
      child: BlocConsumer<ContractDetailCubit, ContractDetailState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: onStateChanged,
        builder: (context, state) {
          final contract = state.contract;
          if (state.status != ContractDetailStatus.ready || contract == null) {
            return ContractStatusScaffold(status: state.status);
          }
          return ContractDocumentLifecycle(
            child: buildContract(context, state, contract),
          );
        },
      ),
    );
  }

  Widget buildContract(
    BuildContext context,
    ContractDetailState state,
    Contract contract,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final view = contractPageViewOf(
      ContractPageInput(
        l10n: l10n,
        contract: contract,
        summary: state.summary,
        viewer: viewer,
        now: clock(),
        isDocumentSlow: state.isDocumentSlow,
        signingPhase: state.signingPhase,
        hasTriedSigning: state.hasTriedSigning,
      ),
    );
    void onAction(ContractAction action) =>
        runAction(context, action, contract, state.summary);
    final signing = context.watch<ContractSigningCubit>().state;
    return ContractPageScaffold(
      view: view,
      onAction: onAction,
      busyAction: signing.status == ContractSigningStatus.loading
          ? ContractAction.reopenSigning
          : state.isRefreshing
          ? ContractAction.refresh
          : null,
      onRefresh: context.read<ContractDetailCubit>().refresh,
      otherProposals: view.offersOtherProposals
          ? buildOtherProposals?.call(contract)
          : null,
    );
  }
}

class ContractPageScaffold extends StatelessWidget {
  const ContractPageScaffold({
    required this.view,
    required this.onAction,
    this.busyAction,
    this.onRefresh,
    this.otherProposals,
    super.key,
  });

  final ContractPageView view;
  final ContractActionCallback onAction;
  final ContractAction? busyAction;
  final RefreshCallback? onRefresh;
  final Widget? otherProposals;

  @override
  Widget build(BuildContext context) {
    final body = ContractPageBody(
      view: view,
      onAction: onAction,
      otherProposals: otherProposals,
    );
    final onRefresh = this.onRefresh;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: contractAppBarOf(context, view, onAction: onAction),
      body: onRefresh == null
          ? body
          : RefreshIndicator(
              color: context.palette.action,
              onRefresh: onRefresh,
              child: body,
            ),
      bottomNavigationBar: switch (view.footer) {
        null => null,
        final footer => ContractPageFooter(
          footer: footer,
          busyAction: busyAction,
          onAction: onAction,
        ),
      },
    );
  }
}

VanepAppBar contractAppBarOf(
  BuildContext context,
  ContractPageView view, {
  required ContractActionCallback onAction,
}) {
  final l10n = AppLocalizations.of(context)!;
  if (view.isClosable) {
    return VanepAppBar(
      leading: const CloseButton(),
      backgroundColor: context.palette.surface,
    );
  }
  return VanepAppBar(
    title: l10n.contractDetailTitle,
    actions: [
      if (view.showsChat)
        IconButton(
          tooltip: l10n.contractTalk,
          icon: Icon(contractActionIcon(ContractAction.talk)),
          onPressed: () => onAction(ContractAction.talk),
        ),
    ],
  );
}

class ContractStatusScaffold extends StatelessWidget {
  const ContractStatusScaffold({required this.status, super.key});

  final ContractDetailStatus status;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        title: AppLocalizations.of(context)!.contractDetailTitle,
      ),
      body: status == ContractDetailStatus.failed
          ? VanepLoadFailedView(
              onRetry: context.read<ContractDetailCubit>().load,
            )
          : const ContractDetailSkeleton(),
    );
  }
}
