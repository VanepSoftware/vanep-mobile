import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

/// Keeping gives the family at least this long to answer, as the API does.
const keepAnswerWindow = Duration(hours: 24);

class KeepProposalSheet extends StatefulWidget {
  const KeepProposalSheet({
    required this.proposal,
    required this.keepLabel,
    this.clock = DateTime.now,
    super.key,
  });

  final Proposal proposal;

  // "Manter R$ 340".
  final String keepLabel;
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
    return BlocConsumer<KeepProposalCubit, KeepProposalState>(
      listener: onStateChanged,
      builder: (context, state) => PopScope(
        canPop: !state.isSubmitting,
        child: VanepSheetLayout(
          title: l10n.driverAdjustmentQuestion(widget.keepLabel),
          subtitle: formatKeptDeadline(l10n, proposal, widget.clock()),
          secondaryLabel: l10n.clientProposalsCancelKeep,
          onSecondary: () => Navigator.of(context).maybePop(),
          primaryLabel: l10n.driverAdjustmentKeepSend,
          primaryIcon: Icons.check,
          isPrimaryLoading: state.isSubmitting,
          onPrimary: () => cubit.keep(message.text),
          children: [
            if (cubit.conversationToken != null)
              VanepTextField(
                label: l10n.proposalAdjustmentMessage,
                labelTrailing: Text(
                  l10n.driverFieldOptional,
                  style: context.typography.cardSubtitle,
                ),
                controller: message,
                maxLength: keepProposalMessageMaxLength,
                minLines: 2,
                maxLines: 4,
                onChanged: (_) {},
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

// Keeping never leaves the family less than the window above to answer.
String formatKeptDeadline(
  AppLocalizations l10n,
  Proposal proposal,
  DateTime now,
) {
  if (proposal.validUntil.difference(now) >= keepAnswerWindow) {
    return l10n.driverAdjustmentKeepUntil(
      formatDayAndMonth(l10n, proposal.validUntil),
    );
  }
  final extended = now.add(keepAnswerWindow);
  return l10n.driverAdjustmentKeepExtraTime(
    formatDayAndMonth(l10n, extended),
    formatTimeOfDay(l10n, extended),
  );
}
