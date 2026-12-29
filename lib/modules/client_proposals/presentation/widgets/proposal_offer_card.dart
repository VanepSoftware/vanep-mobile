import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_installment_price.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposals_building_blocks.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/version_changes_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

// The driver, the monthly price and, while the proposal is open, what changed
// and until when to answer.
class ProposalOfferCard extends StatelessWidget {
  const ProposalOfferCard({
    required this.request,
    required this.proposal,
    required this.now,
    required this.isOpen,
    this.previousVersion,
    super.key,
  });

  final ClientServiceRequest request;
  final Proposal proposal;
  final DateTime now;
  final bool isOpen;
  final Proposal? previousVersion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final previous = isOpen ? previousVersion : null;
    return VanepCard(
      // The line of the deadline is tall enough to be tapped.
      padding: EdgeInsets.fromLTRB(16, 16, 16, isOpen ? 6 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProposalDriverHeader(request: request, showVerified: true),
          Divider(height: 36, color: context.palette.divider),
          ProposalPrice(proposal: proposal, fontSize: 40),
          if (previous != null)
            MonthlyPriceChange(
              differenceCents:
                  proposal.installmentAmountCents -
                  previous.installmentAmountCents,
            ),
          if (isOpen)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                ProposalAnswerDeadline(
                  label: l10n.proposalAnswerUntil(
                    formatDayAndMonth(l10n, proposal.validUntil),
                  ),
                  isUrgent: isExpiryUrgent(now, proposal.validUntil),
                ),
                if (previous != null)
                  VanepLinkButton(
                    label: l10n.proposalDetailCompare,
                    leadingIcon: Icons.compare_arrows,
                    onPressed: () => showVersionChangesSheet(
                      context,
                      previous: previous,
                      current: proposal,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class ProposalPrice extends StatelessWidget {
  const ProposalPrice({
    required this.proposal,
    required this.fontSize,
    super.key,
  });

  final Proposal proposal;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    // With large text the price shrinks instead of being cut.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: VanepInstallmentPrice(
        amountCents: proposal.installmentAmountCents,
        installments: proposal.installments,
        amountStyle: proposalPriceStyle(context.palette)
            .copyWith(fontSize: fontSize, letterSpacing: -1.3),
        countStyle: proposalInstallmentsSuffixStyle(context.palette),
      ),
    );
  }
}

class MonthlyPriceChange extends StatelessWidget {
  const MonthlyPriceChange({required this.differenceCents, super.key});

  final int differenceCents;

  @override
  Widget build(BuildContext context) {
    if (differenceCents == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final isCheaper = differenceCents < 0;
    final amount = formatMoney(l10n, differenceCents.abs());
    final color = isCheaper
        ? context.palette.success
        : context.palette.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        label: isCheaper
            ? l10n.proposalChangeLess(amount)
            : l10n.proposalChangeMore(amount),
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(
              isCheaper ? Icons.arrow_downward : Icons.arrow_upward,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 5),
            Text(
              amount,
              style: context.typography.ratingLabel.copyWith(
                fontSize: 15,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProposalAnswerDeadline extends StatelessWidget {
  const ProposalAnswerDeadline({
    required this.label,
    required this.isUrgent,
    super.key,
  });

  final String label;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final color = isUrgent
        ? context.palette.warningText
        : context.palette.textPrimary;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule, size: 18, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: context.typography.ratingLabel.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
