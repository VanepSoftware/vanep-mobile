import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/proposal_composer_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_conditions_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_review_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_schedule_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_values_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_detail_skeleton.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/proposal_sent_view.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/send_obstacle_view.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

class ProposalComposerPage extends StatelessWidget {
  const ProposalComposerPage({
    required this.requirements,
    required this.onOpenNegotiations,
    this.clock = DateTime.now,
    super.key,
  });

  final DriverRequirementActions requirements;
  final VoidCallback onOpenNegotiations;
  final DateTime Function() clock;

  Future<void> showFailure(
    BuildContext context,
    NegotiationFailure failure,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    if (isNegotiationOutdated(failure)) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      Navigator.of(context).pop(ProposalComposerOutcome.outdated);
      return;
    }
    final cubit = context.read<ProposalComposerCubit>();
    final tryAgain = await showVanepNoticeSheet(
      context: context,
      illustration: VanepIllustrationAsset.contractProblem,
      title: l10n.proposalComposerNotSentTitle,
      text: failure is NegotiationNetworkFailure
          ? l10n.proposalComposerNotSentMessage
          : negotiationFailureMessage(l10n, failure),
      actionLabel: l10n.proposalComposerNotSentRetry,
      dismissLabel: l10n.clientProposalsCancelKeep,
    );
    if (tryAgain && !cubit.isClosed) await cubit.send();
  }

  Future<void> resolveVan(ProposalComposerCubit cubit, DriverVan van) async {
    await requirements.onOpenVanDocuments(van);
    await refresh(cubit, cubit.refreshCompliance);
  }

  Future<void> resolveDocument(
    ProposalComposerCubit cubit,
    BlockedDocument document,
  ) async {
    final van = document.van;
    if (van != null) return resolveVan(cubit, van);
    await requirements.onOpenPersonalDocuments();
    await refresh(cubit, cubit.refreshCompliance);
  }

  Future<void> refresh(
    ProposalComposerCubit cubit,
    Future<void> Function() load,
  ) async {
    if (!cubit.isClosed) await load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProposalComposerCubit, ProposalComposerState>(
      listenWhen: (previous, current) =>
          current.status == ProposalComposerStatus.ready &&
          current.failure != null &&
          previous.isSending,
      listener: (context, state) => showFailure(context, state.failure!),
      builder: (context, state) {
        final setup = state.setup;
        final sentProposal = state.sentProposal;
        if (setup != null && sentProposal != null) {
          void close() =>
              Navigator.of(context).pop(ProposalComposerOutcome.sent);
          return ProposalSentView(
            request: setup.request,
            proposal: sentProposal,
            clock: clock,
            onClose: close,
            onOpenProposal: close,
            onOpenNegotiations: onOpenNegotiations,
          );
        }
        return PopScope(
          canPop:
              state.visitedSteps.length == 1 &&
              state.obstacle == null &&
              !state.isSending,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) context.read<ProposalComposerCubit>().goBack();
          },
          child: Scaffold(
            backgroundColor: context.palette.surface,
            appBar: buildAppBar(context, state),
            body: buildBody(context, state),
            bottomNavigationBar: setup == null || state.obstacle != null
                ? null
                : ComposerFooter(
                    state: state,
                    cubit: context.read<ProposalComposerCubit>(),
                  ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget buildAppBar(
    BuildContext context,
    ProposalComposerState state,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final request = state.setup?.request;
    final arguments = context.read<ProposalComposerCubit>().arguments;
    return VanepAppBar(
      title: proposalComposerTitle(
        l10n,
        isNewVersion: arguments.previousProposalToken != null,
      ),
      caption: request == null
          ? null
          : formatRequestChildrenFirstNames(l10n, request),
    );
  }

  Widget buildBody(BuildContext context, ProposalComposerState state) {
    final cubit = context.read<ProposalComposerCubit>();
    final setup = state.setup;
    final obstacle = state.obstacle;
    if (state.status == ProposalComposerStatus.loadFailed) {
      return VanepLoadFailedView(onRetry: cubit.load);
    }
    if (setup == null) return const DriverDetailSkeleton();
    if (obstacle != null) {
      return SendObstacleView(
        obstacle: obstacle,
        onRegisterVan: () async {
          await requirements.onRegisterVan();
          await refresh(cubit, cubit.refreshCompliance);
          await refresh(cubit, cubit.refreshVans);
        },
        onRegisterAddress: () async {
          await requirements.onOpenPersonalAddress();
          await refresh(cubit, cubit.refreshPersonalAddress);
        },
        onOpenDocuments: () async {
          await requirements.onOpenDocuments();
          await refresh(cubit, cubit.refreshCompliance);
        },
        onOpenDocument: (document) => resolveDocument(cubit, document),
      );
    }
    return ComposerStepView(
      key: ValueKey((state.step, state.visitedSteps.length)),
      state: state,
      setup: setup,
      cubit: cubit,
      onResolveVan: (van) => resolveVan(cubit, van),
    );
  }
}

class ComposerStepView extends StatelessWidget {
  const ComposerStepView({
    required this.state,
    required this.setup,
    required this.cubit,
    required this.onResolveVan,
    super.key,
  });

  final ProposalComposerState state;
  final ProposalComposerSetup setup;
  final ProposalComposerCubit cubit;
  final ValueChanged<DriverVan> onResolveVan;

  String? describeStep(AppLocalizations l10n) {
    if (setup.isNewVersion) return null;
    return switch (state.step) {
      ProposalComposerStep.price => l10n.proposalComposerValuesSubtitle(
        setup.draft.items.length,
      ),
      ProposalComposerStep.schedule => l10n.proposalComposerScheduleSubtitle,
      ProposalComposerStep.conditions =>
        setup.hasDefaultConditions
            ? l10n.proposalComposerConditionsFromLast
            : l10n.proposalComposerConditionsChoose,
      ProposalComposerStep.review => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final subtitle = describeStep(l10n);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        // A new version changes one thing, so there is no path to follow.
        if (!setup.isNewVersion) ...[
          ComposerProgress(step: state.step),
          const SizedBox(height: 22),
        ],
        Semantics(
          header: true,
          child: Text(
            proposalComposerStepTitle(
              l10n,
              state.step,
              isNewVersion: setup.isNewVersion,
            ),
            style: context.typography.pageTitle,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: context.typography.cardSubtitle.copyWith(fontSize: 15),
          ),
        ],
        const SizedBox(height: 20),
        switch (state.step) {
          ProposalComposerStep.price => ComposerValuesStep(
            state: state,
            cubit: cubit,
          ),
          ProposalComposerStep.schedule => ComposerScheduleStep(
            setup: setup,
            errors: state.stepErrors,
            cubit: cubit,
          ),
          ProposalComposerStep.conditions => ComposerConditionsStep(
            state: state,
            setup: setup,
            cubit: cubit,
            onResolveVan: onResolveVan,
          ),
          ProposalComposerStep.review => ComposerReviewStep(
            state: state,
            setup: setup,
            cubit: cubit,
            onResolveVan: onResolveVan,
          ),
        },
      ],
    );
  }
}

class ComposerProgress extends StatelessWidget {
  const ComposerProgress({required this.step, super.key});

  final ProposalComposerStep step;

  @override
  Widget build(BuildContext context) {
    const steps = ProposalComposerStep.values;
    return Semantics(
      label: AppLocalizations.of(context)!
          .proposalComposerProgress(step.index + 1, steps.length),
      child: Row(
        children: [
          for (final current in steps) ...[
            if (current != steps.first) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: current.index <= step.index
                      ? context.palette.action
                      : context.palette.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ComposerFooter extends StatelessWidget {
  const ComposerFooter({required this.state, required this.cubit, super.key});

  final ProposalComposerState state;
  final ProposalComposerCubit cubit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isReview = state.step == ProposalComposerStep.review;
    return VanepBottomBar(
      child: isReview
          ? VanepPrimaryButton(
              label: state.isNewVersion
                  ? l10n.proposalComposerSendVersion
                  : l10n.proposalComposerSend,
              leadingIcon: Icons.send_outlined,
              isLoading: state.isSending,
              onPressed: state.canContinue ? cubit.send : null,
            )
          : VanepPrimaryButton(
              label: state.isNewVersion
                  ? l10n.proposalComposerReviewVersion
                  : l10n.proposalComposerContinue,
              trailingIcon: Icons.arrow_forward,
              onPressed: state.canContinue ? cubit.goForward : null,
            ),
    );
  }
}
