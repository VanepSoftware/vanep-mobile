import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/decline_note.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_choice_card.dart';

// Closes with true when the negotiation has to be read again.
class ProposalDeclineSheet extends StatefulWidget {
  const ProposalDeclineSheet({super.key});

  @override
  State<ProposalDeclineSheet> createState() => ProposalDeclineSheetState();
}

class ProposalDeclineSheetState extends State<ProposalDeclineSheet> {
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void onStateChanged(BuildContext context, ProposalDeclineState state) {
    if (state.declinedProposal != null) return Navigator.of(context).pop(true);
    if (state.failure case final failure?) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(AppLocalizations.of(context)!, failure),
      );
      if (isNegotiationOutdated(failure)) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalDeclineCubit>();
    return BlocConsumer<ProposalDeclineCubit, ProposalDeclineState>(
      listenWhen: (previous, current) =>
          current.declinedProposal != previous.declinedProposal ||
          current.failure != previous.failure,
      listener: onStateChanged,
      builder: (context, state) {
        return PopScope(
          canPop: !state.isSending,
          child: VanepSheetLayout(
            title: l10n.proposalDeclineTitle,
            secondaryLabel: l10n.proposalConfirmBack,
            onSecondary: () => Navigator.of(context).maybePop(),
            primaryLabel: l10n.proposalDetailDecline,
            isPrimaryDestructive: true,
            isPrimaryLoading: state.isSending,
            onPrimary: state.canSend ? cubit.send : null,
            children: [
              Text(
                l10n.proposalDeclineReasonTitle,
                style: context.typography.sectionTitle,
              ),
              const SizedBox(height: 8),
              ProposalChoiceCard(
                options: ProposalDeclineReason.values,
                labelOf: (reason) => proposalDeclineReasonLabel(l10n, reason),
                selected: state.reason,
                onSelected: cubit.selectReason,
              ),
              if (state.reason != null) ...[
                const SizedBox(height: 20),
                VanepTextField(
                  label: l10n.proposalAdjustmentMessage,
                  controller: note,
                  hintText: l10n.proposalMessageHint,
                  maxLength: declineNoteMaxLength,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: cubit.changeNote,
                ),
              ],
              const SizedBox(height: 16),
              VanepInlineNote(text: l10n.proposalDeclineClosesNegotiation),
            ],
          ),
        );
      },
    );
  }
}
