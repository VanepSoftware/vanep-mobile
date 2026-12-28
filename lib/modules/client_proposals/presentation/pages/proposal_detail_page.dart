import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/accept_rejection_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/accept_consent_sheet.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/accept_rejection_sheet.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_actions.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_skeleton.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_detail_body.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/request_detail_body.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

Future<void> declineFromDetail(
  BuildContext context, {
  required ProposalDetailActions actions,
  required ClientServiceRequest request,
  required Proposal proposal,
}) async {
  final cubit = context.read<ProposalDetailCubit>();
  if (await actions.onDecline(request, proposal)) await cubit.load();
}

Future<void> showAcceptPrompt(
  BuildContext context, {
  required AcceptPrompt prompt,
  required ProposalDetailActions actions,
  required ClientServiceRequest request,
  required Proposal proposal,
}) async {
  final cubit = context.read<ProposalDetailCubit>();
  switch (prompt) {
    case AcceptConsentPrompt():
      final consent = await showAcceptConsentSheet(context);
      if (consent != null) await cubit.accept(consent);
    case AcceptRejectionPrompt(:final rejection):
      final action = await showAcceptRejectionSheet(
        context,
        rejection: rejection,
        proposal: proposal,
        canChat: request.conversationToken != null,
      );
      await runAcceptRejectionAction(
        action,
        actions: actions,
        request: request,
        proposal: proposal,
      );
      await cubit.load();
  }
}

Future<void> runAcceptRejectionAction(
  AcceptRejectionAction? action, {
  required ProposalDetailActions actions,
  required ClientServiceRequest request,
  required Proposal proposal,
}) async {
  switch (action) {
    case AcceptRejectionAction.askAdjustment:
      await actions.onAskAdjustment(request, proposal);
    case AcceptRejectionAction.searchDriver:
      actions.onSearchDriver();
    case AcceptRejectionAction.openChat:
      actions.onChat(request);
    case AcceptRejectionAction.openPersonalAddress:
      await actions.onOpenPersonalAddress();
    case null:
      return;
  }
}

class ProposalDetailPage extends StatelessWidget {
  const ProposalDetailPage({
    required this.actions,
    this.clock = DateTime.now,
    super.key,
  });

  final ProposalDetailActions actions;
  final DateTime Function() clock;

  void onStateChanged(BuildContext context, ProposalDetailState state) {
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final request = state.request;
    final accepted = state.acceptedProposal;
    final proposal = state.proposal;
    if (state.acceptPrompt case final prompt?
        when request != null && proposal != null) {
      showAcceptPrompt(
        context,
        prompt: prompt,
        actions: actions,
        request: request,
        proposal: proposal,
      );
      return;
    }
    if (state.status == ProposalDetailStatus.notFound) {
      VanepFeedback.showError(context, l10n.negotiationFailureNotFound);
      navigator.pop(true);
    } else if (accepted != null && request != null) {
      actions.onAccepted(request, accepted);
    } else if (state.actionFailure case final failure?) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalDetailCubit>();

    return BlocConsumer<ProposalDetailCubit, ProposalDetailState>(
      listenWhen: (previous, current) =>
          current.status != previous.status ||
          current.actionFailure != previous.actionFailure ||
          current.acceptedProposal != previous.acceptedProposal ||
          current.acceptPrompt != previous.acceptPrompt,
      listener: onStateChanged,
      builder: (context, state) {
        final request = state.request;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: state.isRequestMode
                ? l10n.proposalDetailRequestTitle
                : l10n.proposalDetailTitle,
            caption: request == null
                ? null
                : l10n.clientProposalsForChild(
                    formatRequestChildren(l10n, request),
                  ),
            actions: [
              if (request != null && request.conversationToken != null)
                IconButton(
                  tooltip: l10n.clientProposalsChat,
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () => actions.onChat(request),
                ),
            ],
          ),
          body: switch (state.status) {
            ProposalDetailStatus.ready when request != null => RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  if (state.proposal case final proposal?)
                    ProposalDetailBody(
                      state: state,
                      request: request,
                      proposal: proposal,
                      actions: actions,
                      now: clock(),
                      onDecline: () => declineFromDetail(
                        context,
                        actions: actions,
                        request: request,
                        proposal: proposal,
                      ),
                    )
                  else
                    RequestDetailBody(
                      state: state,
                      request: request,
                      actions: actions,
                      now: clock(),
                    ),
                ],
              ),
            ),
            ProposalDetailStatus.loadFailed => VanepLoadFailedView(
              onRetry: cubit.load,
            ),
            _ => DetailSkeleton(
              sectionHeights: const [44, 190],
              showsPrice: !state.isRequestMode,
            ),
          },
          bottomNavigationBar: request == null
              ? null
              : DetailFooter(
                  state: state,
                  request: request,
                  actions: actions,
                  now: clock(),
                ),
        );
      },
    );
  }
}

class DetailFooter extends StatelessWidget {
  const DetailFooter({
    required this.state,
    required this.request,
    required this.actions,
    required this.now,
    super.key,
  });

  final ProposalDetailState state;
  final ClientServiceRequest request;
  final ProposalDetailActions actions;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final proposal = state.proposal;
    final currentProposal = request.currentProposal;
    final content = switch (state.stageAt(now)) {
      NegotiationStage.proposalOpen when proposal != null =>
        ProposalAnswerButtons(
          state: state,
          request: request,
          proposal: proposal,
          actions: actions,
        ),
      NegotiationStage.contractedElsewhere => VanepPrimaryButton(
        label: l10n.proposalSeeContract,
        leadingIcon: Icons.receipt_long_outlined,
        onPressed: actions.onOpenContracts,
      ),
      NegotiationStage.oldVersion || NegotiationStage.answered
          when currentProposal != null =>
        VanepPrimaryButton(
          label: proposal == null
              ? l10n.clientProposalsSeeProposal
              : l10n.proposalDetailSeeCurrent,
          trailingIcon: Icons.arrow_forward,
          onPressed: () => context.read<ProposalDetailCubit>().showVersion(
            currentProposal.token,
          ),
        ),
      _ => null,
    };
    return content == null
        ? const SizedBox.shrink()
        : VanepBottomBar(child: content);
  }
}

class ProposalAnswerButtons extends StatelessWidget {
  const ProposalAnswerButtons({
    required this.state,
    required this.request,
    required this.proposal,
    required this.actions,
    super.key,
  });

  final ProposalDetailState state;
  final ClientServiceRequest request;
  final Proposal proposal;
  final ProposalDetailActions actions;

  Future<void> askAdjustment(BuildContext context) async {
    final cubit = context.read<ProposalDetailCubit>();
    if (await actions.onAskAdjustment(request, proposal)) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: VanepSecondaryButton(
            label: l10n.proposalDetailAskAdjustment,
            icon: Icons.tune,
            onPressed: state.isAcceptBusy ? null : () => askAdjustment(context),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: VanepPrimaryButton(
            label: l10n.proposalDetailAccept,
            leadingIcon: Icons.check,
            isLoading: state.isAcceptBusy,
            onPressed: state.canAccept
                ? context.read<ProposalDetailCubit>().requestAccept
                : null,
          ),
        ),
      ],
    );
  }
}
