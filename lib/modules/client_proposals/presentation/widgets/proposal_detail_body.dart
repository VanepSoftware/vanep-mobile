import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/proposal_detail_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/decline_reason_card.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_actions.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/other_proposals_section.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_offer_card.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_summary_section.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/request_detail_body.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_students_section.dart';

class ProposalDetailBody extends StatelessWidget {
  const ProposalDetailBody({
    required this.state,
    required this.request,
    required this.proposal,
    required this.actions,
    required this.now,
    required this.onDecline,
    super.key,
  });

  final ProposalDetailState state;
  final ClientServiceRequest request;
  final Proposal proposal;
  final ProposalDetailActions actions;
  final DateTime now;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final stage = state.stageAt(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: detailSectionSpacing,
      children: switch (stage) {
        NegotiationStage.accepted => [
          DetailHero(
            illustration: VanepIllustrationAsset.proposalAccepted,
            title: l10n.negotiationHistoryAccepted,
            text: proposal.contractToken == null
                ? null
                : l10n.proposalAcceptedContractReady,
          ),
          if (proposal.contractToken case final contractToken?)
            VanepPrimaryButton(
              label: l10n.proposalSeeContract,
              leadingIcon: Icons.receipt_long_outlined,
              onPressed: () => actions.onOpenContract(contractToken),
            ),
          ProposalSummarySection(proposal: proposal),
        ],
        NegotiationStage.proposalExpired => [
          DetailHero(
            illustration: VanepIllustrationAsset.proposalExpired,
            title: l10n.proposalExpiredTitle,
            text: proposalExpiredText(l10n, request, proposal),
          ),
          if (closedServiceRequestStatuses.contains(request.status))
            NextNegotiationButtons(
              onSearchDriver: actions.onSearchDriver,
              askAgainLabel: l10n.proposalAskAgain,
              onAskAgain: () => actions.onAskAgain(request),
              asksAgainFirst: true,
            )
          else
            NextNegotiationButtons(
              onSearchDriver: actions.onSearchDriver,
              onChat: request.conversationToken == null
                  ? null
                  : () => actions.onChat(request),
            ),
          ProposalSummarySection(proposal: proposal),
        ],
        NegotiationStage.requestExpired => [
          RequestExpiredSections(
            request: request,
            otherProposals: state.otherProposals,
            actions: actions,
            now: now,
          ),
          ProposalSummarySection(proposal: proposal),
        ],
        NegotiationStage.declinedByFamily => [
          DetailHero(
            illustration: VanepIllustrationAsset.contractCancelled,
            title: l10n.proposalDeclinedTitle,
            text: l10n.proposalDeclinedOn(
              formatDayAndMonth(l10n, proposal.updatedAt),
            ),
          ),
          if (proposal.declineReason case final reason?)
            DeclineReasonCard(
              icon: Icons.chat_bubble_outline,
              reason: proposalDeclineReasonLabel(l10n, reason),
              note: proposal.declineNote,
            ),
          NextNegotiationButtons(
            onSearchDriver: actions.onSearchDriver,
            askAgainLabel: l10n.proposalAskAgain,
            onAskAgain: () => actions.onAskAgain(request),
          ),
          ProposalSummarySection(proposal: proposal),
        ],
        NegotiationStage.cancelledByFamily => [
          DetailHero(
            illustration: VanepIllustrationAsset.contractCancelled,
            title: l10n.requestCancelledTitle,
            text: l10n.requestCancelledOn(
              formatDayAndMonth(l10n, request.updatedAt),
            ),
          ),
          NextNegotiationButtons(
            onSearchDriver: actions.onSearchDriver,
            askAgainLabel: l10n.proposalAskAgain,
            onAskAgain: () => actions.onAskAgain(request),
          ),
          ProposalSummarySection(proposal: proposal),
        ],
        NegotiationStage.endedByDriver => [
          EndedByDriverHero(
            request: request,
            title: l10n.negotiationEndedByDriverTitle,
          ),
          NextNegotiationButtons(onSearchDriver: actions.onSearchDriver),
          if (state.otherProposals.isNotEmpty)
            OtherProposalsSection(
              requests: state.otherProposals,
              now: now,
              onOpen: actions.onOpenNegotiation,
            ),
          ProposalSummarySection(proposal: proposal),
        ],
        _ => readableSections(l10n, stage),
      },
    );
  }

  // The whole proposal: open, replaced by a newer version or closed by a
  // contract with another driver.
  List<Widget> readableSections(
    AppLocalizations l10n,
    NegotiationStage? stage,
  ) {
    final isOpen = stage == NegotiationStage.proposalOpen;
    final message = proposal.message?.trim() ?? '';
    return [
      ?proposalStageNotice(l10n, stage, request, proposal),
      ProposalOfferCard(
        request: request,
        proposal: proposal,
        now: now,
        isOpen: isOpen,
        previousVersion: state.previousVersion,
      ),
      if (message.isNotEmpty)
        DetailQuoteSection(
          title: l10n.proposalDetailMessageTitle,
          text: message,
        ),
      DetailConditionsSection(proposal: proposal),
      ProposalStudentsSection(
        proposal: proposal,
        counterpartName: request.driverName,
        isDriver: false,
      ),
      NegotiationHistorySection(events: state.history, isDriver: false),
      if (isOpen)
        VanepSecondaryButton(
          label: l10n.proposalDeclineTitle,
          isDestructive: true,
          onPressed: state.isAcceptBusy ? null : onDecline,
        ),
    ];
  }
}

VanepNoticeBanner? proposalStageNotice(
  AppLocalizations l10n,
  NegotiationStage? stage,
  ClientServiceRequest request,
  Proposal proposal,
) {
  return switch (stage) {
    NegotiationStage.proposalOpen when proposal.awaitingCredentials =>
      VanepNoticeBanner(
        icon: Icons.hourglass_top,
        title: l10n.proposalAwaitingReleaseTitle,
        message: l10n.proposalAwaitingReleaseMessage,
      ),
    NegotiationStage.oldVersion => VanepNoticeBanner(
      icon: Icons.history,
      tone: VanepNoticeTone.info,
      title: l10n.proposalOldVersionTitle,
      message: switch (request.currentProposal) {
        final current? when current.version > proposal.version =>
          l10n.proposalOldVersionMessage(
            current.version,
            formatMoney(l10n, current.installmentAmountCents),
          ),
        _ => null,
      },
    ),
    NegotiationStage.contractedElsewhere => VanepNoticeBanner(
      icon: Icons.handshake_outlined,
      tone: VanepNoticeTone.info,
      title: l10n.detailContractedElsewhereTitle,
      message: l10n.proposalContractedElsewhereMessage,
    ),
    _ => null,
  };
}
