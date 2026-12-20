import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

/// Keeping gives the family at least this long to answer, as the API does.
const keepAnswerWindow = Duration(hours: 24);

class KeepProposalSheet extends StatefulWidget {
  const KeepProposalSheet({
    required this.proposal,
    this.clock = DateTime.now,
    super.key,
  });

  final Proposal proposal;
  final DateTime Function() clock;

  @override
  State<KeepProposalSheet> createState() => KeepProposalSheetState();
}

class KeepProposalSheetState extends State<KeepProposalSheet> {
  final message = TextEditingController();

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  void onStateChanged(BuildContext context, KeepProposalState state) {
    final l10n = AppLocalizations.of(context)!;
    final kept = state.keptProposal;
    if (kept != null) {
      if (state.hasMessageFailed) {
        VanepFeedback.showError(context, l10n.keepProposalMessageNotSent);
      } else {
        VanepFeedback.showInfo(context, l10n.driverAdjustmentKept);
      }
      Navigator.of(context).pop(kept);
    } else if (state.failure case final failure?
        when isNegotiationOutdated(failure)) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<KeepProposalCubit>();
    final proposal = widget.proposal;
    final getsExtraTime =
        proposal.validUntil.difference(widget.clock()) < keepAnswerWindow;

    return BlocConsumer<KeepProposalCubit, KeepProposalState>(
      listener: onStateChanged,
      builder: (context, state) => PopScope(
        canPop: !state.isSubmitting,
        child: VanepSheetLayout(
          title: l10n.keepProposalSheetTitle(proposal.version),
          secondaryLabel: l10n.keepProposalCancel,
          onSecondary: () => Navigator.of(context).maybePop(),
          primaryLabel: l10n.keepProposalConfirm,
          isPrimaryLoading: state.isSubmitting,
          onPrimary: () => cubit.keep(message.text),
          children: [
            VanepCard(
              child: Column(
                children: [
                  KeepProposalRow(
                    label: l10n.keepProposalValue,
                    value: Text(
                      formatInstallments(
                        l10n,
                        proposal.installments,
                        proposal.installmentAmountCents,
                      ),
                      style: context.typography.cardTitle,
                    ),
                  ),
                  Divider(color: context.palette.divider),
                  KeepProposalRow(
                    label: l10n.keepProposalValidity,
                    value: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l10n.keepProposalValidUntil(
                            formatDayAndMonth(l10n, proposal.validUntil),
                          ),
                          style: context.typography.cardTitle,
                        ),
                        if (getsExtraTime)
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: '('),
                                TextSpan(
                                  text: l10n.keepProposalExtraTime,
                                  style: TextStyle(
                                    color: context.palette.success,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: ' ${l10n.keepProposalExtraTimeSuffix})',
                                ),
                              ],
                            ),
                            style: context.typography.cardSubtitle,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            VanepTextField(
              label: l10n.keepProposalMessageLabel,
              controller: message,
              maxLength: keepProposalMessageMaxLength,
              minLines: 2,
              maxLines: 4,
              onChanged: (_) {},
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: message,
              builder: (context, value, _) => Text(
                '${value.text.characters.length}/$keepProposalMessageMaxLength',
                textAlign: TextAlign.end,
                style: context.typography.cardSubtitle,
              ),
            ),
            // Inline: a snack bar would be drawn behind the open sheet.
            if (state.failure case final failure?
                when !isNegotiationOutdated(failure))
              Text(
                negotiationFailureMessage(l10n, failure),
                style: context.typography.cardSubtitle.copyWith(
                  color: context.palette.dangerText,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class KeepProposalRow extends StatelessWidget {
  const KeepProposalRow({required this.label, required this.value, super.key});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: context.typography.cardSubtitle)),
        value,
      ],
    );
  }
}
