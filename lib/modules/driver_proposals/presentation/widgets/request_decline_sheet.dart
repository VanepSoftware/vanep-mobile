import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/decline_note.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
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
      VanepFeedback.showInfo(
        context,
        widget.endsNegotiation
            ? l10n.driverNegotiationEnded
            : l10n.driverRequestDeclined,
      );
      Navigator.of(context).pop(RequestDeclineOutcome.declined);
    } else if (failure != null) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      if (isNegotiationOutdated(failure)) {
        Navigator.of(context).pop(RequestDeclineOutcome.outdated);
      }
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
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              16 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.endsNegotiation
                      ? l10n.driverNegotiationEndTitle
                      : l10n.driverRequestDeclineTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                DetailNotice(
                  text: widget.endsNegotiation
                      ? l10n.driverNegotiationEndMessage(
                          widget.request.clientFirstName,
                        )
                      : l10n.driverRequestDeclineMessage(
                          widget.request.clientFirstName,
                        ),
                ),
                const SizedBox(height: detailSectionSpacing),
                Text(
                  l10n.proposalDeclineReasonTitle,
                  style: context.typography.sectionTitle,
                ),
                for (final option in widget.reasons)
                  ProposalChoiceOption(
                    label: requestDeclineReasonLabel(
                      l10n,
                      option,
                      endsNegotiation: widget.endsNegotiation,
                    ),
                    isSelected: state.reason == option,
                    onTap: () => cubit.selectReason(option),
                  ),
                const SizedBox(height: 8),
                VanepTextField(
                  label: l10n.proposalAdjustmentMessage,
                  controller: note,
                  hintText: l10n.proposalAdjustmentOptional,
                  maxLength: declineNoteMaxLength,
                  minLines: 2,
                  maxLines: 4,
                  onChanged: cubit.changeNote,
                ),
                const SizedBox(height: detailSectionSpacing),
                VanepPrimaryButton(
                  label: widget.endsNegotiation
                      ? l10n.driverNegotiationEndConfirm
                      : l10n.driverRequestDeclineConfirm,
                  isLoading: state.isSending,
                  onPressed: state.canSend ? cubit.send : null,
                ),
                const SizedBox(height: 8),
                VanepSecondaryButton(
                  label: l10n.clientProposalsCancelKeep,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
