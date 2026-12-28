import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/monthly_amount.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

Future<bool> confirmAcceptAdjustments(
  BuildContext context, {
  required String acceptLabel,
  required ProposalDraft accepted,
}) async {
  final isConfirmed = await showVanepSheet<bool>(
    context: context,
    builder: (_) =>
        AcceptAdjustmentsSheet(acceptLabel: acceptLabel, accepted: accepted),
  );
  return isConfirmed ?? false;
}

class AcceptAdjustmentsSheet extends StatelessWidget {
  const AcceptAdjustmentsSheet({
    required this.acceptLabel,
    required this.accepted,
    super.key,
  });

  final String acceptLabel;

  // The version the family receives.
  final ProposalDraft accepted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final monthly = monthlyAmountOf(accepted);
    final installments = accepted.installments;
    return VanepSheetLayout(
      title: l10n.driverAdjustmentQuestion(acceptLabel),
      subtitle: l10n.driverAdjustmentAcceptMessage(accepted.validDays),
      secondaryLabel: l10n.clientProposalsCancelKeep,
      onSecondary: () => Navigator.of(context).pop(false),
      primaryLabel: l10n.driverAdjustmentAcceptSend,
      primaryIcon: Icons.check,
      onPrimary: () => Navigator.of(context).pop(true),
      children: [
        if (monthly != null && installments != null)
          VanepInfoCard(
            items: [
              VanepInfoItem(
                label: l10n.driverAdjustmentNewProposal,
                value: formatInstallments(l10n, installments, monthly),
              ),
            ],
          ),
      ],
    );
  }
}
