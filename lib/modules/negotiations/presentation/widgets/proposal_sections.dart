import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_installment_price.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_comparison.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';

const detailSectionSpacing = 16.0;

const scheduleLegIconSize = 40.0;

const historyRailWidth = timelineDotRailWidth;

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

const historyConnectorWidth = timelineConnectorWidth;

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
    this.previousVersion,
    this.onCompare,
    super.key,
  });

  final Proposal proposal;
  final DateTime today;
  final String? statusLabel;
  final Proposal? previousVersion;
  final VoidCallback? onCompare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final previous = previousVersion;
    final closedLabel = statusLabel;

    return VanepCard(
      padding: previous == null
          ? const EdgeInsets.all(16)
          : const EdgeInsets.fromLTRB(16, 16, 16, 2),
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
          if (previous != null) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: context.palette.divider),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PriceChangeSummary(
                        change: comparePrices(previous, proposal),
                      ),
                    ),
                  ),
                ),
                ProposalLinkButton(
                  label: l10n.proposalDetailCompare,
                  leadingIcon: Icons.compare_arrows,
                  onPressed: onCompare,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class PriceChangeSummary extends StatelessWidget {
  const PriceChangeSummary({required this.change, super.key});

  final PriceChange change;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (change.isEmpty) return const SizedBox.shrink();
    final amount = formatMoney(l10n, change.totalDifferenceCents.abs());
    final totalColor = change.isCheaper
        ? context.palette.success
        : context.palette.textSecondary;
    final installmentsStyle = context.typography.cardSubtitle.copyWith(
      fontWeight: FontWeight.w600,
    );
    return Semantics(
      label: [
        if (change.hasTotalChanged)
          change.isCheaper
              ? l10n.proposalDetailCheaperBy(amount)
              : l10n.proposalDetailPricierBy(amount),
        if (change.hasInstallmentsChanged)
          l10n.proposalDetailInstallmentsChanged(
            change.previousInstallments,
            change.currentInstallments,
          ),
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (change.hasTotalChanged) ...[
            Icon(
              change.isCheaper ? Icons.arrow_downward : Icons.arrow_upward,
              size: 16,
              color: totalColor,
            ),
            const SizedBox(width: 4),
            Text(
              amount,
              style: context.typography.cardSubtitle.copyWith(
                fontWeight: FontWeight.w700,
                color: totalColor,
              ),
            ),
          ],
          if (change.hasTotalChanged && change.hasInstallmentsChanged)
            Text(' · ', style: context.typography.cardSubtitle),
          if (change.hasInstallmentsChanged) ...[
            Text(
              l10n.installmentsCount(change.previousInstallments),
              style: installmentsStyle,
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                Icons.arrow_forward,
                size: 14,
                color: context.palette.textMuted,
              ),
            ),
            Text(
              l10n.installmentsCount(change.currentInstallments),
              style: installmentsStyle,
            ),
          ],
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
    final fee = proposal.enrollmentFeeCents;
    return DetailSection(
      title: l10n.proposalDetailConditionsTitle,
      child: Column(
        children: [
          DetailInfoRow(
            label: l10n.proposalDetailPeriod,
            values: [formatProposalPeriod(l10n, proposal)],
          ),
          DetailInfoRow(
            label: l10n.proposalDetailDueDay,
            values: [l10n.proposalDetailDueDayValue(proposal.dueDay)],
          ),
          if (fee != null)
            DetailInfoRow(
              label: l10n.proposalDetailEnrollmentFee,
              values: [formatMoney(l10n, fee)],
            ),
          DetailInfoRow(
            label: l10n.proposalDetailAdjustment,
            values: [adjustmentPolicyLabel(l10n, proposal.adjustmentPolicy)],
          ),
          DetailInfoRow(
            label: l10n.proposalDetailCancellation,
            values: [
              cancellationPolicyLabel(l10n, proposal.cancellationPolicy),
            ],
          ),
        ],
      ),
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
          color: context.palette.textSecondary,
          height: 1.5,
        ),
      ),
    );
  }
}

class NegotiationHistorySection extends StatelessWidget {
  const NegotiationHistorySection({required this.events, super.key});

  final List<NegotiationEvent> events;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DetailSection(
      title: l10n.proposalDetailHistoryTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, event) in events.indexed)
            NegotiationHistoryEntry(
              title: negotiationEventTitle(l10n, event),
              date: formatDayMonthAndTime(l10n, event.at),
              isCurrent: event is ProposalSentEvent && event.isOpen,
              showsConnector: index < events.length - 1,
            ),
        ],
      ),
    );
  }
}

class NegotiationHistoryEntry extends StatelessWidget {
  const NegotiationHistoryEntry({
    required this.title,
    required this.date,
    this.isCurrent = false,
    this.showsConnector = false,
    super.key,
  });

  final String title;
  final String date;
  final bool isCurrent;
  final bool showsConnector;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: historyRailWidth,
            child: Column(
              children: [
                const SizedBox(height: 5),
                VanepCurrentDot(
                  isCurrent: isCurrent,
                  semanticLabel: l10n.negotiationHistoryCurrent,
                ),
                if (showsConnector)
                  Expanded(
                    child: Container(
                      width: historyConnectorWidth,
                      margin: const EdgeInsets.only(top: 4),
                      color: context.palette.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showsConnector ? 14 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: context.typography.cardSubtitle.copyWith(
                        color: context.palette.textPrimary,
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(date, style: context.typography.cardSubtitle),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
