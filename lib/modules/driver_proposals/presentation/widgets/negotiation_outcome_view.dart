import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_state.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_section.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_card.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_proposal_view.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/decline_reason_card.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

// The end of a negotiation, or of a proposal: what happened, why, and what the
// driver can do now.
class NegotiationOutcomeView extends StatelessWidget {
  const NegotiationOutcomeView({
    required this.detail,
    required this.now,
    required this.actions,
    required this.onSendAnother,
    super.key,
  });

  final DriverNegotiationDetail detail;
  final DateTime now;
  final DriverNegotiationActions actions;
  final VoidCallback onSendAnother;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final request = detail.request;
    final proposal = detail.latestProposal;
    final updatedOn = formatDayAndMonth(l10n, request.updatedAt);
    return switch (detail.stage) {
      DriverNegotiationStage.accepted => OutcomeBody(
        illustration: VanepIllustrationAsset.proposalAccepted,
        title: l10n.driverProposalAcceptedTitle,
        text: isWaitingForSignatures(request)
            ? l10n.driverProposalAcceptedMessage
            : null,
        action: contractActionOf(l10n, proposal),
        children: [if (proposal != null) ProposalSummarySection(proposal)],
      ),
      DriverNegotiationStage.proposalExpired => OutcomeBody(
        illustration: VanepIllustrationAsset.proposalExpired,
        title: l10n.driverProposalExpiredTitle,
        text: [
          if (proposal != null)
            l10n.driverProposalExpiredOn(
              formatDayAndMonth(l10n, proposal.validUntil),
            ),
          if (canSendAnother)
            l10n.driverProposalSendAnotherBy(
              formatDayAndMonth(l10n, request.expiresAt),
            ),
        ].join('\n'),
        action: canSendAnother
            ? VanepPrimaryButton(
                label: l10n.driverProposalSendAnother,
                leadingIcon: Icons.send_outlined,
                onPressed: onSendAnother,
              )
            : null,
        children: [
          if (proposal != null) ProposalSummarySection(proposal),
          if (!canSendAnother) seeNegotiationsButton(l10n),
        ],
      ),
      DriverNegotiationStage.proposalDeclined => OutcomeBody(
        illustration: VanepIllustrationAsset.contractCancelled,
        title: l10n.driverProposalDeclinedTitle,
        children: [
          if (proposal != null) ...[
            if (proposal.declineReason case final reason?)
              DeclineReasonCard(
                icon: proposalDeclineReasonIcon(reason),
                reason: proposalDeclineReasonLabel(l10n, reason),
                note: proposal.declineNote,
              ),
            ProposalSummarySection(proposal),
          ],
          seeNegotiationsButton(l10n),
        ],
      ),
      DriverNegotiationStage.declinedByDriver => OutcomeBody(
        illustration: VanepIllustrationAsset.contractCancelled,
        title: proposal == null
            ? l10n.driverRequestDeclinedTitle
            : l10n.driverNegotiationEndedTitle,
        text: proposal == null
            ? l10n.driverRequestDeclinedOn(updatedOn)
            : l10n.driverNegotiationEndedOn(updatedOn),
        children: [
          DriverAnswerSection(
            request: request,
            isNegotiation: proposal != null,
          ),
          OtherPendingSection(now: now, actions: actions),
        ],
      ),
      DriverNegotiationStage.contractedElsewhere => OutcomeBody(
        illustration: VanepIllustrationAsset.contractCancelled,
        title: proposal == null
            ? l10n.requestClosedTitle
            : l10n.driverProposalClosedTitle,
        children: [
          VanepNoticeBanner(
            icon: Icons.handshake_outlined,
            tone: VanepNoticeTone.info,
            title: l10n.driverContractedElsewhere,
          ),
          ...whatIsNext(l10n, proposal),
        ],
      ),
      DriverNegotiationStage.cancelledByFamily => OutcomeBody(
        illustration: VanepIllustrationAsset.contractCancelled,
        title: l10n.requestCancelledTitle,
        text: l10n.driverRequestCancelledOn(updatedOn),
        children: whatIsNext(l10n, proposal),
      ),
      DriverNegotiationStage.requestExpired ||
      DriverNegotiationStage.open ||
      DriverNegotiationStage.waitingForFamily ||
      DriverNegotiationStage.adjustmentRequested => OutcomeBody(
        illustration: VanepIllustrationAsset.proposalUnanswered,
        title: l10n.driverRequestExpiredTitle,
        children: [
          VanepNoticeBanner(
            icon: Icons.timer_off_outlined,
            title: l10n.driverRequestExpiredNotice,
            message: l10n.driverRequestExpiredOn(
              formatDayAndMonth(l10n, request.expiresAt),
              formatTimeOfDay(l10n, request.expiresAt),
            ),
          ),
          OtherPendingSection(now: now, actions: actions),
        ],
      ),
    };
  }

  bool get canSendAnother =>
      detail.takesProposals && detail.request.expiresAt.isAfter(now);

  Widget? contractActionOf(AppLocalizations l10n, Proposal? proposal) {
    final contractToken = proposal?.contractToken;
    if (contractToken == null) return null;
    return VanepPrimaryButton(
      label: l10n.proposalSeeContract,
      leadingIcon: Icons.receipt_long_outlined,
      onPressed: () => actions.onOpenContract(contractToken),
    );
  }

  // A proposal that ended shows its summary; a request that never had one
  // shows what else waits for the driver.
  List<Widget> whatIsNext(AppLocalizations l10n, Proposal? proposal) {
    if (proposal == null) {
      return [OtherPendingSection(now: now, actions: actions)];
    }
    return [ProposalSummarySection(proposal), seeNegotiationsButton(l10n)];
  }

  Widget seeNegotiationsButton(AppLocalizations l10n) {
    return VanepPrimaryButton(
      label: l10n.driverSeeNegotiations,
      leadingIcon: Icons.request_quote_outlined,
      onPressed: actions.onOpenNegotiations,
    );
  }
}

bool isWaitingForSignatures(DriverServiceRequest request) {
  final contract = request.currentProposal?.contract;
  return contract == null ||
      contract.status == ContractStatus.awaitingSignatures;
}

class OutcomeBody extends StatelessWidget {
  const OutcomeBody({
    required this.illustration,
    required this.title,
    required this.children,
    this.text,
    this.action,
    super.key,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        VanepEmptyState(illustration: illustration, title: title, text: text),
        for (final child in [?action, ...children]) ...[
          const SizedBox(height: detailSectionSpacing),
          child,
        ],
      ],
    );
  }
}

class ProposalSummarySection extends StatelessWidget {
  const ProposalSummarySection(this.proposal, {super.key});

  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: context.palette.divider,
    );
    return DriverSection(
      title: l10n.driverProposalSummary,
      child: VanepCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DriverProposalPrice(
              amountCents: proposal.installmentAmountCents,
              installments: proposal.installments,
            ),
            const SizedBox(height: 12),
            for (final (label, value) in [
              (
                l10n.proposalConditionPeriod,
                formatCalendarRange(l10n, proposal.startsOn, proposal.endsOn),
              ),
              (
                l10n.proposalDetailDueDay,
                l10n.proposalConditionDueDay(proposal.dueDay),
              ),
            ]) ...[
              divider,
              VanepInfoLine(
                item: VanepInfoItem(label: label, value: value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DriverAnswerSection extends StatelessWidget {
  const DriverAnswerSection({
    required this.request,
    required this.isNegotiation,
    super.key,
  });

  final DriverServiceRequest request;
  final bool isNegotiation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reason = request.declineReason;
    final note = request.declineNote?.trim() ?? '';
    if (reason == null) return const SizedBox.shrink();
    return DriverSection(
      title: l10n.driverYourAnswer,
      child: VanepCard(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                requestDeclineReasonLabel(
                  l10n,
                  reason,
                  endsNegotiation: isNegotiation,
                ),
                style: context.typography.cardTitle,
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.detailQuotedText(note),
                  style: context.typography.body.copyWith(
                    color: context.palette.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class OtherPendingSection extends StatelessWidget {
  const OtherPendingSection({
    required this.now,
    required this.actions,
    super.key,
  });

  final DateTime now;
  final DriverNegotiationActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<OtherNegotiationsCubit, List<DriverServiceRequest>>(
      builder: (context, requests) {
        if (requests.isEmpty) return const SizedBox.shrink();
        return DriverSection(
          title: l10n.driverOthersPending(requests.length),
          child: VanepMenuCard(
            items: [
              for (final request in requests)
                driverNegotiationMenuItem(
                  l10n,
                  request: request,
                  subtitle: l10n.driverOtherPendingSubject(
                    request.clientFirstName,
                    formatPendingSubject(l10n, request),
                  ),
                  status: formatDaysLeft(l10n, driverDeadlineOf(request), now),
                  onTap: () => actions.onOpenNegotiation(request.token),
                ),
            ],
          ),
        );
      },
    );
  }
}
