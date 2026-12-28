import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/negotiation_stage.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/proposal_detail_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/decline_reason_card.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_actions.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/other_proposals_section.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/student_detail_contents.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

// A request that has no proposal.
class RequestDetailBody extends StatelessWidget {
  const RequestDetailBody({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: detailSectionSpacing,
      children: switch (state.stageAt(now)) {
        NegotiationStage.waitingForDriver => [
          VanepHeroCard(
            illustration: VanepIllustrationAsset.requestSent,
            title: l10n.requestWaitingTitle(firstNameOf(request.driverName)),
            text: l10n.requestWaitingMessage(
              formatWeekdayDateAndTime(l10n, request.expiresAt),
            ),
          ),
          RequestNextSteps(request: request),
          YourRequestSection(request: request),
          if (request.notes case final notes? when notes.isNotEmpty)
            DetailTextSection(title: l10n.requestNotesTitle, text: notes),
          VanepSecondaryButton(
            label: l10n.detailSearchOtherDriver,
            icon: Icons.search,
            onPressed: actions.onSearchDriver,
          ),
          VanepSecondaryButton(
            label: l10n.clientProposalsCancelRequest,
            isDestructive: true,
            isLoading: state.isCancelling,
            onPressed: () => confirmCancelDetailRequest(context, request),
          ),
        ],
        NegotiationStage.contractedElsewhere => [
          VanepNoticeBanner(
            icon: Icons.handshake_outlined,
            tone: VanepNoticeTone.info,
            title: l10n.detailContractedElsewhereTitle,
            message: l10n.requestContractedElsewhereMessage,
          ),
          YourRequestSection(request: request),
          NegotiationHistorySection(events: state.history, isDriver: false),
        ],
        NegotiationStage.endedByDriver => [
          EndedByDriverHero(request: request, title: l10n.requestDeclinedTitle),
          NextNegotiationButtons(onSearchDriver: actions.onSearchDriver),
          if (state.otherProposals.isNotEmpty)
            OtherProposalsSection(
              requests: state.otherProposals,
              now: now,
              onOpen: actions.onOpenNegotiation,
            ),
        ],
        NegotiationStage.requestExpired => [
          RequestExpiredSections(
            request: request,
            otherProposals: state.otherProposals,
            actions: actions,
            now: now,
          ),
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
            askAgainLabel: l10n.requestAskAgain,
            onAskAgain: () => actions.onAskAgain(request),
          ),
          YourRequestSection(request: request),
        ],
        // The driver answered while the request was open on the screen.
        _ => [
          YourRequestSection(request: request),
          NegotiationHistorySection(events: state.history, isDriver: false),
        ],
      },
    );
  }
}

class RequestExpiredSections extends StatelessWidget {
  const RequestExpiredSections({
    required this.request,
    required this.otherProposals,
    required this.actions,
    required this.now,
    super.key,
  });

  final ClientServiceRequest request;
  final List<ClientServiceRequest> otherProposals;
  final ProposalDetailActions actions;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: detailSectionSpacing,
      children: [
        DetailHero(
          illustration: VanepIllustrationAsset.proposalUnanswered,
          title: l10n.requestExpiredTitle,
        ),
        VanepNoticeBanner(
          icon: Icons.timer_off_outlined,
          title: l10n.requestExpiredReason,
          message: l10n.requestExpiredMessage(
            formatDateAndTime(l10n, request.expiresAt),
          ),
        ),
        NextNegotiationButtons(
          onSearchDriver: actions.onSearchDriver,
          askAgainLabel: l10n.requestAskAgain,
          onAskAgain: () => actions.onAskAgain(request),
        ),
        if (otherProposals.isNotEmpty)
          OtherProposalsSection(
            requests: otherProposals,
            now: now,
            onOpen: actions.onOpenNegotiation,
          ),
      ],
    );
  }
}

class DetailHero extends StatelessWidget {
  const DetailHero({
    required this.illustration,
    required this.title,
    this.text,
    super.key,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 36, bottom: 4),
      child: VanepHero(illustration: illustration, title: title, text: text),
    );
  }
}

class EndedByDriverHero extends StatelessWidget {
  const EndedByDriverHero({
    required this.request,
    required this.title,
    super.key,
  });

  final ClientServiceRequest request;
  final String title;

  @override
  Widget build(BuildContext context) {
    final reason = request.declineReason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: detailSectionSpacing,
      children: [
        DetailHero(
          illustration: driverDeclineIllustration(reason),
          title: title,
        ),
        if (reason != null)
          DeclineReasonCard(
            icon: driverDeclineIcon(reason),
            reason: driverDeclineReasonForFamily(
              AppLocalizations.of(context)!,
              reason,
            ),
            note: request.declineNote,
          ),
      ],
    );
  }
}

class RequestNextSteps extends StatelessWidget {
  const RequestNextSteps({required this.request, super.key});

  final ClientServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DetailSection(
      title: l10n.requestNextStepsTitle,
      child: VanepTimeline(
        entries: [
          VanepTimelineEntry(
            label: l10n.requestStepSent,
            state: VanepTimelineState.done,
            date: formatDayAndMonth(l10n, request.createdAt),
          ),
          VanepTimelineEntry(
            label: l10n.requestStepDriverAnswers,
            state: VanepTimelineState.current,
            date: l10n.requestStepUntil(
              formatDayAndMonth(l10n, request.expiresAt),
            ),
          ),
          VanepTimelineEntry(label: l10n.requestStepYouDecide),
          VanepTimelineEntry(label: l10n.requestStepContract),
        ],
      ),
    );
  }
}

class YourRequestSection extends StatelessWidget {
  const YourRequestSection({required this.request, super.key});

  final ClientServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProposalsSectionTitle(title: l10n.requestYoursTitle),
        VanepMenuCard(
          items: [
            for (final item in request.items)
              studentMenuItem(
                name: item.dependentName,
                seed: item.dependentToken,
                subtitle: item.schoolName,
                onTap: () => openStudentDetail(
                  context,
                  title: firstNameOf(item.dependentName),
                  caption: l10n.studentDetailRequestTo(request.driverName),
                  content: clientRequestStudentContent(l10n, item),
                ),
              ),
            VanepMenuItem(
              leading: const VanepMenuPlainIcon(Icons.event_outlined),
              label: l10n.requestStartsOn(
                formatDayAndShortMonth(l10n, request.desiredStartDate),
              ),
              trailing: const SizedBox.shrink(),
            ),
          ],
        ),
      ],
    );
  }
}
