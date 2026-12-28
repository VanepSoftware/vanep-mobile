import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

class ProposalSentView extends StatelessWidget {
  const ProposalSentView({
    required this.request,
    required this.proposal,
    required this.onClose,
    required this.onOpenProposal,
    required this.onOpenNegotiations,
    this.clock = DateTime.now,
    super.key,
  });

  final DriverServiceRequest request;
  final Proposal proposal;
  final VoidCallback onClose;
  final VoidCallback onOpenProposal;
  final VoidCallback onOpenNegotiations;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final names = formatRequestChildrenFirstNames(l10n, request);
    final wasSentToday =
        calendarDaysBetween(proposal.createdAt.toLocal(), clock()) == 0;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        backgroundColor: context.palette.surface,
        leading: IconButton(
          tooltip: l10n.proposalSentClose,
          icon: const Icon(Icons.close),
          onPressed: onClose,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          VanepHero(
            illustration: VanepIllustrationAsset.requestSent,
            title: l10n.proposalSentTitle,
            text: l10n.proposalSentMessage,
          ),
          const SizedBox(height: 24),
          VanepCard(
            child: VanepTimeline(
              entries: [
                VanepTimelineEntry(
                  label: l10n.proposalSentStep,
                  date: wasSentToday
                      ? l10n.proposalSentToday
                      : formatDayAndMonth(l10n, proposal.createdAt),
                  state: VanepTimelineState.done,
                ),
                VanepTimelineEntry(
                  label: l10n.driverProposalFamilyAnswers,
                  date: l10n.driverProposalUntil(
                    formatDayAndMonth(l10n, proposal.validUntil),
                  ),
                  state: VanepTimelineState.current,
                ),
                VanepTimelineEntry(label: l10n.proposalSentContract),
                VanepTimelineEntry(
                  label: l10n.proposalSentFirstTrip,
                  date: formatDayAndShortMonth(l10n, proposal.startsOn),
                ),
              ],
            ),
          ),
          const SizedBox(height: detailSectionSpacing),
          VanepMenuCard(
            items: [
              VanepMenuItem(
                label: names,
                subtitle: formatInstallments(
                  l10n,
                  proposal.installments,
                  proposal.installmentAmountCents,
                ),
                leading: VanepInitialAvatar(
                  name: names,
                  seed:
                      request.items.firstOrNull?.dependentToken ??
                      request.token,
                ),
                onTap: onOpenProposal,
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: VanepBottomBar(
        child: VanepPrimaryButton(
          label: l10n.driverSeeNegotiations,
          leadingIcon: Icons.request_quote_outlined,
          onPressed: onOpenNegotiations,
        ),
      ),
    );
  }
}
