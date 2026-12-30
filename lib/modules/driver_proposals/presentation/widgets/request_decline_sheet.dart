import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_section.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/decline_note.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_choice_card.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

class RequestDeclineSheet extends StatefulWidget {
  const RequestDeclineSheet({required this.request, super.key});

  final DriverServiceRequest request;

  bool get endsNegotiation => request.currentProposal != null;

  List<RequestDeclineReason> get reasons => endsNegotiation
      ? RequestDeclineReason.forNegotiation
      : RequestDeclineReason.forNewRequest;

  @override
  State<RequestDeclineSheet> createState() => RequestDeclineSheetState();
}

class RequestDeclineSheetState extends State<RequestDeclineSheet> {
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void onStateChanged(BuildContext context, RequestDeclineState state) {
    final l10n = AppLocalizations.of(context)!;
    final failure = state.failure;
    if (state.declinedRequest != null) {
      Navigator.of(context).pop(RequestDeclineOutcome.declined);
    } else if (failure != null && isNegotiationOutdated(failure)) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      Navigator.of(context).pop(RequestDeclineOutcome.outdated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<RequestDeclineCubit>();

    return BlocConsumer<RequestDeclineCubit, RequestDeclineState>(
      listenWhen: (previous, current) =>
          current.declinedRequest != previous.declinedRequest ||
          current.failure != previous.failure,
      listener: onStateChanged,
      builder: (context, state) {
        return PopScope(
          canPop: !state.isSending,
          child: VanepSheetLayout(
            title: widget.endsNegotiation
                ? l10n.driverNegotiationEndTitle
                : l10n.driverRequestDeclineTitle,
            secondaryLabel: l10n.clientProposalsCancelKeep,
            onSecondary: () => Navigator.of(context).maybePop(),
            primaryLabel: widget.endsNegotiation
                ? l10n.driverNegotiationEndSend
                : l10n.driverRequestDeclineSend,
            isPrimaryDestructive: true,
            isPrimaryLoading: state.isSending,
            onPrimary: state.canSend ? cubit.send : null,
            children: [
              DriverSection(
                title: l10n.proposalDeclineReasonTitle,
                child: ProposalChoiceCard(
                  options: widget.reasons,
                  labelOf: (reason) => requestDeclineReasonLabel(
                    l10n,
                    reason,
                    endsNegotiation: widget.endsNegotiation,
                  ),
                  selected: state.reason,
                  onSelected: cubit.selectReason,
                ),
              ),
              const SizedBox(height: detailSectionSpacing),
              VanepTextField(
                label: l10n.proposalAdjustmentMessage,
                labelTrailing: Text(
                  l10n.driverFieldOptional,
                  style: context.typography.cardSubtitle,
                ),
                controller: note,
                maxLength: declineNoteMaxLength,
                minLines: 2,
                maxLines: 4,
                onChanged: cubit.changeNote,
              ),
              const SizedBox(height: 14),
              VanepInlineNote(text: l10n.driverDeclineFamilySees),
              // Inline: a snack bar would be drawn behind the open sheet.
              if (state.failure case final failure?
                  when !isNegotiationOutdated(failure)) ...[
                const SizedBox(height: 10),
                Text(
                  negotiationFailureMessage(l10n, failure),
                  style: context.typography.cardSubtitle.copyWith(
                    color: context.palette.dangerText,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
