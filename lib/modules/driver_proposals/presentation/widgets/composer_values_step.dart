import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_input_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_section.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_value_fields.dart';

class ComposerValuesStep extends StatefulWidget {
  const ComposerValuesStep({
    required this.state,
    required this.cubit,
    super.key,
  });

  final ProposalComposerState state;
  final ProposalComposerCubit cubit;

  @override
  State<ComposerValuesStep> createState() => ComposerValuesStepState();
}

class ComposerValuesStepState extends State<ComposerValuesStep> {
  TextEditingController? monthly;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (monthly != null) return;
    final cents = widget.state.monthlyAmountCents;
    monthly = TextEditingController(
      text: cents == null
          ? ''
          : formatMoneyInput(AppLocalizations.of(context)!.localeName, cents),
    );
  }

  @override
  void dispose() {
    monthly?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = widget.state;
    final installments = state.draft?.installments ?? proposalMaxInstallments;
    final total = state.draft?.totalAmountCents;
    final monthlyCents = state.monthlyAmountCents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.setup?.previousVersion case final previous?)
          FamilyAskedNotice(previous: previous),
        ProposalFieldCard(
          label: l10n.driverAdjustmentMonthly,
          control: ProposalAmountField(
            controller: monthly!,
            semanticsLabel: l10n.driverAdjustmentMonthly,
            onChanged: widget.cubit.changeMonthlyAmount,
          ),
        ),
        const SizedBox(height: 12),
        ProposalFieldCard(
          label: l10n.driverAdjustmentInstallments,
          control: ProposalInstallmentsStepper(
            installments: installments,
            onChanged: widget.cubit.changeInstallments,
          ),
        ),
        const SizedBox(height: detailSectionSpacing),
        if (total == null || monthlyCents == null)
          VanepInlineNote(text: l10n.proposalComposerTotalHint)
        else
          ContractTotalSection(
            totalCents: total,
            monthlyCents: monthlyCents,
            installments: installments,
          ),
      ],
    );
  }
}

class ContractTotalSection extends StatelessWidget {
  const ContractTotalSection({
    required this.totalCents,
    required this.monthlyCents,
    required this.installments,
    super.key,
  });

  final int totalCents;
  final int monthlyCents;
  final int installments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DriverSection(
      title: l10n.proposalComposerTotal,
      child: VanepCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(l10n, totalCents),
                style: proposalPriceStyle(context.palette),
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: context.palette.divider),
            VanepInfoLine(
              item: VanepInfoItem(
                label: l10n.driverAdjustmentInCount(installments),
                value: l10n.driverAdjustmentPerMonth(
                  formatMoney(l10n, monthlyCents),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The price or the installments the family asked for, next to what the
// proposal says today.
class FamilyAskedNotice extends StatelessWidget {
  const FamilyAskedNotice({required this.previous, super.key});

  final Proposal previous;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asked = [
      for (final suggestion in latestSuggestionsOf(
        pendingAdjustmentsOf(previous),
      ))
        ?switch (suggestion) {
          PriceSuggestion(:final installmentAmountCents) => (
            formatMoney(l10n, installmentAmountCents),
            formatMoney(l10n, previous.installmentAmountCents),
          ),
          InstallmentsSuggestion(:final installments) => (
            l10n.installmentsCount(installments),
            l10n.installmentsCount(previous.installments),
          ),
          PeriodSuggestion() || ScheduleSuggestion() => null,
        },
    ];
    return Column(
      children: [
        for (final (value, current) in asked) ...[
          VanepNoticeBanner(
            icon: Icons.tune,
            tone: VanepNoticeTone.info,
            title: l10n.proposalComposerFamilyAsked(value),
            message: l10n.proposalComposerYoursIs(current),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
      ],
    );
  }
}
