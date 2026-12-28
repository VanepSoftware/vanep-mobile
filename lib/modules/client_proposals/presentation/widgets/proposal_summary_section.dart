import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_offer_card.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';

// A proposal that is over, in a few lines.
class ProposalSummarySection extends StatelessWidget {
  const ProposalSummarySection({required this.proposal, super.key});

  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProposalsSectionTitle(title: l10n.proposalSummaryTitle),
        VanepCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProposalPrice(proposal: proposal, fontSize: 30),
              const SizedBox(height: 14),
              for (final item in [
                VanepInfoItem(
                  label: l10n.proposalSummaryTotal,
                  value: formatMoney(l10n, proposal.totalAmountCents),
                ),
                VanepInfoItem(
                  label: l10n.proposalConditionPeriod,
                  value: formatCalendarRange(
                    l10n,
                    proposal.startsOn,
                    proposal.endsOn,
                  ),
                ),
                VanepInfoItem(
                  label: l10n.proposalDetailDueDay,
                  value: l10n.proposalConditionDueDay(proposal.dueDay),
                ),
              ]) ...[
                Divider(height: 1, color: context.palette.divider),
                VanepInfoLine(item: item),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
