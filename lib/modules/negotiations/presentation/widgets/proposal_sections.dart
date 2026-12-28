import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_installment_price.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const detailSectionSpacing = 20.0;

TextStyle proposalPriceStyle(VanepPalette palette) => TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.8,
  height: 1.1,
  color: palette.textPrimary,
  fontFeatures: [FontFeature.tabularFigures()],
);

TextStyle proposalInstallmentsSuffixStyle(VanepPalette palette) => TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w600,
  letterSpacing: 0,
  color: palette.textSecondary,
);

class DetailSection extends StatelessWidget {
  const DetailSection({
    required this.title,
    required this.child,
    this.trailing,
    super.key,
  });

  final String title;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProposalsSectionTitle(title: title, trailing: trailing),
        VanepCard(child: child),
      ],
    );
  }
}

typedef DetailInfoRow = VanepInfoRow;

typedef DetailNotice = VanepInlineNote;

class ProposalValueCard extends StatelessWidget {
  const ProposalValueCard({
    required this.proposal,
    required this.today,
    this.statusLabel,
    super.key,
  });

  final Proposal proposal;
  final DateTime today;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final closedLabel = statusLabel;

    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.proposalDetailVersion(proposal.version).toUpperCase(),
                  style: context.typography.overline,
                ),
              ),
              if (closedLabel != null)
                ProposalStatusText(text: closedLabel)
              else
                VanepExpiryChip(
                  label: l10n.proposalDetailExpiresOn(
                    formatDayAndMonth(l10n, proposal.validUntil),
                  ),
                  isUrgent: isExpiryUrgent(today, proposal.validUntil),
                ),
            ],
          ),
          const SizedBox(height: 12),
          VanepInstallmentPrice(
            amountCents: proposal.installmentAmountCents,
            installments: proposal.installments,
            amountStyle: proposalPriceStyle(context.palette),
            countStyle: proposalInstallmentsSuffixStyle(context.palette),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.proposalDetailTotal(
              formatMoney(l10n, proposal.totalAmountCents),
            ),
            style: context.typography.cardSubtitle,
          ),
        ],
      ),
    );
  }
}

class DetailConditionsSection extends StatelessWidget {
  const DetailConditionsSection({required this.proposal, super.key});

  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProposalsSectionTitle(title: l10n.proposalDetailConditionsTitle),
        VanepInfoCard(
          items: [
            if (proposal.vehicle case final vehicle?)
              VanepInfoItem(
                icon: Icons.airport_shuttle_outlined,
                label: l10n.proposalComposerVanTitle,
                value: l10n.proposalComposerVanName(
                  vehicle.model,
                  vehicle.plate,
                ),
              ),
            VanepInfoItem(
              icon: Icons.date_range_outlined,
              label: l10n.proposalConditionPeriod,
              value: formatCalendarDayRange(
                l10n,
                proposal.startsOn,
                proposal.endsOn,
              ),
            ),
            VanepInfoItem(
              icon: Icons.event_repeat_outlined,
              label: l10n.proposalDetailDueDay,
              value: l10n.proposalConditionDueDay(proposal.dueDay),
            ),
            if (proposal.enrollmentFeeCents case final fee?)
              VanepInfoItem(
                icon: Icons.bookmark_border,
                label: l10n.proposalDetailEnrollmentFee,
                value: formatMoney(l10n, fee),
              ),
            VanepInfoItem(
              icon: Icons.trending_up,
              label: l10n.proposalDetailAdjustment,
              value: adjustmentPolicyLabel(l10n, proposal.adjustmentPolicy),
            ),
            VanepInfoItem(
              icon: Icons.event_busy_outlined,
              label: l10n.proposalDetailCancellation,
              value: cancellationPolicyLabel(l10n, proposal.cancellationPolicy),
            ),
          ],
        ),
      ],
    );
  }
}

class DetailTextSection extends StatelessWidget {
  const DetailTextSection({required this.title, required this.text, super.key});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DetailSection(
      title: title,
      child: Text(
        text,
        style: context.typography.body.copyWith(
          color: context.palette.textPrimary,
        ),
      ),
    );
  }
}

class DetailQuoteSection extends StatelessWidget {
  const DetailQuoteSection({
    required this.title,
    required this.text,
    super.key,
  });

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DetailSection(
      title: title,
      child: Text(
        l10n.detailQuotedText(text),
        style: context.typography.body.copyWith(
          color: context.palette.textPrimary,
          height: 1.5,
        ),
      ),
    );
  }
}

class NegotiationHistorySection extends StatelessWidget {
  const NegotiationHistorySection({
    required this.events,
    required this.isDriver,
    this.next,
    super.key,
  });

  final List<NegotiationEvent> events;
  final bool isDriver;

  // What is awaited now, after everything that happened.
  final VanepTimelineEntry? next;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isOpen = events.any(
      (event) => event is ProposalSentEvent && event.isOpen,
    );
    return DetailSection(
      title: l10n.proposalDetailHistoryTitle,
      child: VanepTimeline(
        entries: [
          for (final (index, event) in events.indexed)
            VanepTimelineEntry(
              label: negotiationEventTitle(l10n, event, isDriver: isDriver),
              date: formatDayAndMonth(l10n, event.at),
              state: negotiationEventState(
                event,
                isLast: next == null && index == events.length - 1,
                isOpen: isOpen,
              ),
            ),
          ?next,
        ],
      ),
    );
  }
}
