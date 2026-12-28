import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_page_body.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_row_items.dart';

// The contract about to be signed in one card: the price, the terms, who is
// in it and what to read.
class ContractPriceCard extends StatelessWidget {
  const ContractPriceCard({
    required this.price,
    required this.rows,
    required this.onAction,
    super.key,
  });

  final ContractPriceView price;
  final List<ContractRowView> rows;
  final ContractActionCallback onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final fee = price.enrollmentFee;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: context.palette.divider,
    );
    return Material(
      color: context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        side: BorderSide(color: context.palette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: ContractAmount(
              amount: price.total,
              caption: price.installments,
              onSeeInstallments: () => onAction(ContractAction.seeInstallments),
            ),
          ),
          divider,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 12,
              children: [
                if (fee != null)
                  ContractTerm(
                    label: l10n.contractRowEnrollmentFee,
                    value: fee,
                  ),
                ContractTerm(
                  label: l10n.contractRowPeriod,
                  value: price.period,
                ),
              ],
            ),
          ),
          for (final row in rows) ...[
            divider,
            VanepMenuTile(
              item: contractRowItemOf(
                context,
                row,
                onAction: onAction,
                isBesidePeople: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ContractAmount extends StatelessWidget {
  const ContractAmount({
    required this.amount,
    required this.caption,
    required this.onSeeInstallments,
    this.title,
    super.key,
  });

  final String amount;
  final String caption;
  final VoidCallback onSeeInstallments;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final support = context.typography.cardSubtitle.copyWith(fontSize: 14);
    // Large text sends the link under the amount.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title case final title?) Text(title, style: support),
              Text(
                amount,
                style: context.typography.pageTitle.copyWith(
                  fontSize: 28,
                  letterSpacing: -0.8,
                  height: 1.25,
                ),
              ),
              Text(caption, style: support),
            ],
          ),
          VanepLinkButton(
            label: contractActionLabel(
              AppLocalizations.of(context)!,
              ContractAction.seeInstallments,
            ),
            showsChevron: true,
            onPressed: onSeeInstallments,
          ),
        ],
      ),
    );
  }
}

class ContractTerm extends StatelessWidget {
  const ContractTerm({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.typography.cardSubtitle),
          const SizedBox(height: 2),
          Text(
            value,
            style: context.typography.ratingLabel.copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
