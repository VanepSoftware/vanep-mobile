import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_shortcut_grid.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/accept_adjustments_sheet.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_adjustment_view.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_detail_skeleton.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_proposal_view.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_request_view.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/negotiation_outcome_view.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/proposal_sent_view.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

// A negotiation from the request to its end: what the page shows follows its
// stage.
class DriverNegotiationPage extends StatelessWidget {
  const DriverNegotiationPage({
    required this.actions,
    this.clock = DateTime.now,
    super.key,
  });

  final DriverNegotiationActions actions;
  final DateTime Function() clock;

  void onStateChanged(BuildContext context, DriverNegotiationState state) {
    final l10n = AppLocalizations.of(context)!;
    final detail = state.detail;
    if (state.status == DriverNegotiationStatus.notFound) {
      VanepFeedback.showError(context, l10n.negotiationFailureNotFound);
      Navigator.of(context).pop();
    } else if (state.needsReviewToAccept && detail != null) {
      compose(
        context,
        detail,
        previous: detail.latestProposal,
        firstStep: ProposalComposerStep.review,
        appliesAdjustments: true,
      );
    } else if (state.actionFailure case final failure?) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      if (isNegotiationOutdated(failure)) {
        context.read<DriverNegotiationCubit>().load();
      }
    }
  }

  // The page reloads whatever happened there: the next stage is another view.
  Future<void> compose(
    BuildContext context,
    DriverNegotiationDetail detail, {
    Proposal? previous,
    ProposalComposerStep firstStep = ProposalComposerStep.price,
    bool appliesAdjustments = false,
  }) async {
    final cubit = context.read<DriverNegotiationCubit>();
    // A new version keeps the van of the one already sent.
    final shownVan = previous == null ? cubit.state.chosenVan : null;
    final van = shownVan != null && shownVan.canOffer
        ? shownVan.van.token
        : null;
    await actions.onComposeProposal(
      ProposalComposerArguments(
        requestToken: detail.request.token,
        previousProposalToken: previous?.token,
        vehicleToken: van == cubit.state.chosenVanToken ? van : null,
        suggestedVehicleToken: van,
        firstStep: firstStep,
        appliesAdjustments: appliesAdjustments,
      ),
    );
    await reload(cubit);
  }

  Future<void> endNegotiation(
    DriverNegotiationCubit cubit,
    DriverServiceRequest request,
  ) async {
    if (await actions.onDecline(request) != null) await reload(cubit);
  }

  Future<void> resolve(
    DriverNegotiationCubit cubit,
    Future<void> Function() open,
  ) async {
    await open();
    await reload(cubit);
  }

  Future<void> reload(DriverNegotiationCubit cubit) async {
    if (!cubit.isClosed) await cubit.load();
  }

  Future<void> keep(
    DriverNegotiationCubit cubit,
    DriverServiceRequest request,
    Proposal proposal,
    String keepLabel,
  ) async {
    final kept = await actions.onKeep(request, proposal, keepLabel);
    if (cubit.isClosed) return;
    if (kept != null) cubit.showKept(kept);
    await cubit.load();
  }

  Future<void> accept(
    BuildContext context,
    DriverNegotiationDetail detail,
    Proposal proposal,
    String acceptLabel,
  ) async {
    final cubit = context.read<DriverNegotiationCubit>();
    final isConfirmed = await confirmAcceptAdjustments(
      context,
      acceptLabel: acceptLabel,
      accepted: applyPendingAdjustments(proposal, detail.request),
    );
    if (isConfirmed && !cubit.isClosed) await cubit.acceptAdjustments();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DriverNegotiationCubit>();

    return BlocConsumer<DriverNegotiationCubit, DriverNegotiationState>(
      listenWhen: (previous, current) =>
          current.status != previous.status ||
          current.needsReviewToAccept && !previous.needsReviewToAccept ||
          current.actionFailure != previous.actionFailure,
      listener: onStateChanged,
      builder: (context, state) {
        final detail = state.detail;
        final sentProposal = state.sentProposal;
        if (detail != null && sentProposal != null) {
          return ProposalSentView(
            request: detail.request,
            proposal: sentProposal,
            clock: clock,
            onClose: cubit.closeSent,
            onOpenProposal: cubit.closeSent,
            onOpenNegotiations: actions.onOpenNegotiations,
          );
        }
        // While the adjustments are being accepted, nothing else can answer
        // them and the page is not left.
        return PopScope(
          canPop: !state.isAccepting,
          child: Scaffold(
            backgroundColor: context.palette.surface,
            appBar: buildAppBar(context, detail),
            body: switch (state.status) {
              DriverNegotiationStatus.ready when detail != null =>
                AbsorbPointer(
                  absorbing: state.isAccepting,
                  child: RefreshIndicator(
                    onRefresh: cubit.load,
                    child: buildStage(context, state, detail),
                  ),
                ),
              DriverNegotiationStatus.loadFailed => VanepLoadFailedView(
                onRetry: cubit.load,
              ),
              _ => const DriverDetailSkeleton(),
            },
            bottomNavigationBar: detail == null
                ? null
                : buildFooter(context, state, detail),
          ),
        );
      },
    );
  }

  PreferredSizeWidget buildAppBar(
    BuildContext context,
    DriverNegotiationDetail? detail,
  ) {
    final l10n = AppLocalizations.of(context)!;
    if (detail == null) return const VanepAppBar();
    final isAdjustment =
        detail.stage == DriverNegotiationStage.adjustmentRequested;
    final isRequest =
        detail.versions.isEmpty || detail.stage == DriverNegotiationStage.open;
    final onChat = isAdjustment ? null : actions.chatWith(detail.request);
    final cubit = context.read<DriverNegotiationCubit>();
    return VanepAppBar(
      title: isAdjustment
          ? l10n.driverProposalsAdjustmentRequested
          : isRequest
          ? l10n.driverRequestDetailsTitle
          : l10n.proposalDetailTitle,
      caption: formatRequestChildrenFirstNames(l10n, detail.request),
      actions: [
        if (onChat != null)
          IconButton(
            tooltip: l10n.clientProposalsChat,
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => resolve(cubit, onChat),
          ),
      ],
    );
  }

  Widget buildStage(
    BuildContext context,
    DriverNegotiationState state,
    DriverNegotiationDetail detail,
  ) {
    final cubit = context.read<DriverNegotiationCubit>();
    final request = detail.request;
    final proposal = detail.latestProposal;
    void end() => endNegotiation(cubit, request);
    return switch (detail.stage) {
      DriverNegotiationStage.open when state.vans?.isEmpty ?? false =>
        DriverRequestWithoutVanView(
          request: request,
          now: clock(),
          onRegisterVan: () =>
              resolve(cubit, actions.requirements.onRegisterVan),
          onDecline: end,
        ),
      DriverNegotiationStage.open => DriverRequestView(
        request: request,
        vans: state.vans,
        chosenVan: state.chosenVan,
        onChooseVan: (van) => cubit.chooseVan(van.token),
        onResolveVan: (van) =>
            resolve(cubit, () => actions.requirements.onOpenVanDocuments(van)),
        onDecline: end,
      ),
      DriverNegotiationStage.waitingForFamily when proposal != null =>
        DriverProposalView(
          detail: detail,
          proposal: proposal,
          onChange: () => compose(
            context,
            detail,
            previous: proposal,
            firstStep: ProposalComposerStep.review,
          ),
          onEnd: end,
          onOpenDocuments: () =>
              resolve(cubit, actions.requirements.onOpenDocuments),
        ),
      DriverNegotiationStage.adjustmentRequested when proposal != null =>
        buildAdjustment(context, detail, proposal),
      _ => NegotiationOutcomeView(
        detail: detail,
        now: clock(),
        actions: actions,
        onSendAnother: () => compose(
          context,
          detail,
          previous: proposal,
          firstStep: ProposalComposerStep.review,
        ),
      ),
    };
  }

  Widget buildAdjustment(
    BuildContext context,
    DriverNegotiationDetail detail,
    Proposal proposal,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverNegotiationCubit>();
    final request = detail.request;
    final changes = findPendingChanges(detail);
    final wording = AdjustmentWording.of(l10n, changes);
    final onChat = actions.chatWith(request);
    return DriverAdjustmentView(
      detail: detail,
      proposal: proposal,
      changes: changes,
      onEnd: () => endNegotiation(cubit, request),
      shortcuts: [
        // Without anything to accept, changing the proposal is in the footer.
        if (wording.accept != null)
          VanepShortcut(
            icon: Icons.edit_outlined,
            label: wording.propose,
            onTap: () => compose(
              context,
              detail,
              previous: proposal,
              firstStep: wording.firstStep,
            ),
          ),
        VanepShortcut(
          icon: Icons.lock_outline,
          label: wording.keep,
          onTap: () => keep(cubit, request, proposal, wording.keep),
        ),
        VanepShortcut(
          icon: Icons.description_outlined,
          label: l10n.clientProposalsSeeProposal,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  DriverProposalReadPage(detail: detail, proposal: proposal),
            ),
          ),
        ),
        if (onChat != null)
          VanepShortcut(
            icon: Icons.chat_bubble_outline,
            label: l10n.clientProposalsChat,
            onTap: () => resolve(cubit, onChat),
          ),
      ],
    );
  }

  Widget? buildFooter(
    BuildContext context,
    DriverNegotiationState state,
    DriverNegotiationDetail detail,
  ) {
    final proposal = detail.latestProposal;
    switch (detail.stage) {
      case DriverNegotiationStage.open:
        if (state.vans?.isEmpty ?? false) return null;
        return DriverRequestFooter(
          answerBy: detail.request.expiresAt,
          onComposeProposal: () => compose(context, detail),
        );
      case DriverNegotiationStage.adjustmentRequested when proposal != null:
        final wording = AdjustmentWording.of(
          AppLocalizations.of(context)!,
          findPendingChanges(detail),
        );
        final acceptLabel = wording.accept;
        return VanepBottomBar(
          child: acceptLabel == null
              ? VanepPrimaryButton(
                  label: wording.propose,
                  leadingIcon: Icons.edit_outlined,
                  onPressed: () => compose(
                    context,
                    detail,
                    previous: proposal,
                    firstStep: wording.firstStep,
                  ),
                )
              : VanepPrimaryButton(
                  label: acceptLabel,
                  leadingIcon: Icons.check,
                  isLoading: state.isAccepting,
                  onPressed: () =>
                      accept(context, detail, proposal, acceptLabel),
                ),
        );
      default:
        return null;
    }
  }
}
