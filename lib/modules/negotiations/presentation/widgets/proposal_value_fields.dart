import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/money_input_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

const amountFieldWidth = 148.0;

const stepperButtonSize = 46.0;

TextStyle proposalFieldValueStyle(BuildContext context) =>
    context.typography.cardTitle.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

// One value of a proposal in a card: its name, what it is today and the
// control that changes it.
class ProposalFieldCard extends StatelessWidget {
  const ProposalFieldCard({
    required this.label,
    required this.control,
    this.hint,
    this.isRequired = false,
    super.key,
  });

  final String label;
  final String? hint;
  final bool isRequired;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VanepFieldLabel(label: label, isRequired: isRequired),
                if (hint case final hint?) ...[
                  const SizedBox(height: 2),
                  Text(hint, style: context.typography.cardSubtitle),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          control,
        ],
      ),
    );
  }
}

class ProposalAmountField extends StatelessWidget {
  const ProposalAmountField({
    required this.controller,
    required this.semanticsLabel,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String semanticsLabel;

  // In cents, or null while there is no amount.
  final ValueChanged<int?> onChanged;

  void changeAmount(String text) {
    final cents = parseMoneyInput(text) ?? 0;
    onChanged(cents > 0 ? cents : null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: amountFieldWidth,
      child: Semantics(
        label: semanticsLabel,
        child: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.end,
          cursorColor: context.palette.action,
          inputFormatters: [MoneyInputFormatter(localeName: l10n.localeName)],
          onChanged: changeAmount,
          style: proposalFieldValueStyle(context),
          decoration: vanepInputDecoration(context).copyWith(
            contentPadding: const EdgeInsets.fromLTRB(4, 13, 14, 13),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text(
                l10n.moneyCurrencySymbol,
                style: context.typography.ratingLabel.copyWith(
                  fontSize: 14,
                  color: context.palette.textSecondary,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(),
          ),
        ),
      ),
    );
  }
}

class ProposalInstallmentsStepper extends StatelessWidget {
  const ProposalInstallmentsStepper({
    required this.installments,
    required this.onChanged,
    super.key,
  });

  final int installments;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProposalStepperButton(
          icon: Icons.remove,
          tooltip: l10n.installmentsStepperLess,
          onPressed: installments > 1
              ? () => onChanged(installments - 1)
              : null,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 62),
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.installmentsCount(installments),
              textAlign: TextAlign.center,
              style: proposalFieldValueStyle(context),
            ),
          ),
        ),
        ProposalStepperButton(
          icon: Icons.add,
          tooltip: l10n.installmentsStepperMore,
          onPressed: installments < proposalMaxInstallments
              ? () => onChanged(installments + 1)
              : null,
        ),
      ],
    );
  }
}

class ProposalStepperButton extends StatelessWidget {
  const ProposalStepperButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(stepperButtonSize),
        foregroundColor: palette.action,
        disabledForegroundColor: palette.textMuted,
        side: BorderSide(color: palette.inputBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
