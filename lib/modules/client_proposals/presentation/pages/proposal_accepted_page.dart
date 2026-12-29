import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

// Where the contract PDF is, as the page shows it: the app wires the page to
// the contract it follows (D17), so the step moves on once the PDF is ready.
enum AcceptedDocumentStep { generating, slow, ready, unavailable }

class ProposalAcceptedPage extends StatelessWidget {
  const ProposalAcceptedPage({
    required this.request,
    required this.proposal,
    required this.onOpenContract,
    this.documentStep = AcceptedDocumentStep.generating,
    this.documentReadyAt,
    this.signatureHoursLeft,
    this.clock = DateTime.now,
    super.key,
  });

  final ClientServiceRequest request;
  final Proposal proposal;
  final ValueChanged<String> onOpenContract;
  final AcceptedDocumentStep documentStep;
  final DateTime? documentReadyAt;

  // "47 h" once the client's deadline to sign is running.
  final String? signatureHoursLeft;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final now = clock();
    final contractToken = proposal.contractToken;
    final isDocumentReady = documentStep == AcceptedDocumentStep.ready;

    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        leading: const CloseButton(),
        backgroundColor: context.palette.surface,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          VanepHero(
            illustration: documentStep == AcceptedDocumentStep.unavailable
                ? VanepIllustrationAsset.contractProblem
                : VanepIllustrationAsset.proposalAccepted,
            title: l10n.proposalAcceptedTitle,
            text: isDocumentReady
                ? l10n.proposalAcceptedReadyToSign
                : l10n.proposalAcceptedMessage,
          ),
          const SizedBox(height: 24),
          VanepCard(
            child: VanepTimeline(
              entries: [
                VanepTimelineEntry(
                  label: l10n.negotiationHistoryAccepted,
                  date: formatMomentOf(l10n, proposal.acceptedAt, now),
                  state: VanepTimelineState.done,
                ),
                documentEntryOf(l10n, now),
                VanepTimelineEntry(
                  label: l10n.proposalAcceptedStepYouSign,
                  detail: !isDocumentReady
                      ? l10n.proposalAcceptedStepSignatureTerm
                      : signatureHoursLeft == null
                      ? null
                      : l10n.proposalAcceptedStepSignatureHoursLeft(
                          signatureHoursLeft!,
                        ),
                  state: isDocumentReady
                      ? VanepTimelineState.current
                      : VanepTimelineState.upcoming,
                ),
                VanepTimelineEntry(label: l10n.proposalAcceptedStepDriverSigns),
                VanepTimelineEntry(
                  label: l10n.proposalAcceptedStepFirstTrip,
                  detail: formatCalendarDate(l10n, proposal.startsOn),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          VanepInlineNote(
            text: l10n.proposalAcceptedOtherNegotiations(
              formatRequestChildren(l10n, request),
            ),
          ),
        ],
      ),
      bottomNavigationBar: VanepBottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (contractToken != null) ...[
              VanepPrimaryButton(
                label: l10n.proposalSeeContract,
                leadingIcon: Icons.receipt_long_outlined,
                onPressed: () => onOpenContract(contractToken),
              ),
              const SizedBox(height: 4),
            ],
            Center(
              child: VanepLinkButton(
                label: l10n.proposalAcceptedSignLater,
                color: context.palette.textSecondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  VanepTimelineEntry documentEntryOf(AppLocalizations l10n, DateTime now) {
    return switch (documentStep) {
      AcceptedDocumentStep.generating => VanepTimelineEntry(
        label: l10n.proposalAcceptedStepDocument,
        detail: l10n.proposalAcceptedStepDocumentHint,
        state: VanepTimelineState.current,
        isBusy: true,
      ),
      AcceptedDocumentStep.slow => VanepTimelineEntry(
        label: l10n.proposalAcceptedStepDocument,
        detail: l10n.proposalAcceptedStepDocumentSlow,
        state: VanepTimelineState.current,
      ),
      AcceptedDocumentStep.ready => VanepTimelineEntry(
        label: l10n.proposalAcceptedStepDocumentReady,
        date: formatMomentOf(l10n, documentReadyAt, now),
        state: VanepTimelineState.done,
      ),
      AcceptedDocumentStep.unavailable => VanepTimelineEntry(
        label: l10n.proposalAcceptedStepDocumentUnavailable,
        detail: l10n.proposalAcceptedStepDocumentUnavailableHint,
        state: VanepTimelineState.current,
      ),
    };
  }
}

// "hoje, 10:12", or the date when the page is opened another day.
String? formatMomentOf(AppLocalizations l10n, DateTime? moment, DateTime now) {
  if (moment == null) return null;
  final local = moment.toLocal();
  return calendarDaysBetween(local, now) == 0
      ? l10n.momentToday(DateFormat.Hm(l10n.localeName).format(local))
      : formatDayMonthAndTime(l10n, moment);
}
