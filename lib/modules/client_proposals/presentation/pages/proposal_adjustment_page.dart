import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/adjustment_fields.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposals_building_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_choice_card.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

class ProposalAdjustmentPage extends StatefulWidget {
  const ProposalAdjustmentPage({required this.request, super.key});

  final ClientServiceRequest request;

  @override
  State<ProposalAdjustmentPage> createState() => ProposalAdjustmentPageState();
}

class ProposalAdjustmentPageState extends State<ProposalAdjustmentPage> {
  final price = TextEditingController();
  final note = TextEditingController();

  @override
  void dispose() {
    price.dispose();
    note.dispose();
    super.dispose();
  }

  void onStateChanged(BuildContext context, ProposalAdjustmentState state) {
    final l10n = AppLocalizations.of(context)!;
    final failure = state.failure;
    if (state.sentProposal != null) {
      VanepFeedback.showInfo(context, l10n.proposalAdjustmentSent);
      Navigator.of(context).pop(true);
    } else if (failure != null) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      if (isNegotiationOutdated(failure)) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalAdjustmentCubit>();
    return BlocConsumer<ProposalAdjustmentCubit, ProposalAdjustmentState>(
      listenWhen: (previous, current) =>
          current.sentProposal != previous.sentProposal ||
          current.failure != previous.failure,
      listener: onStateChanged,
      builder: (context, state) {
        final form = state.form;
        final field = form.field;
        final proposal = form.proposal;
        return PopScope(
          canPop: !state.isSending,
          child: Scaffold(
            backgroundColor: context.palette.surface,
            appBar: VanepAppBar(
              title: l10n.proposalDetailAskAdjustment,
              caption: l10n.clientProposalsForChild(
                formatRequestChildren(l10n, widget.request),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VanepCard(
                    child: ProposalDriverHeader(
                      request: widget.request,
                      showVerified: true,
                      subtitle: l10n.proposalAdjustmentCurrentVersion(
                        proposal.version,
                        formatInstallments(
                          l10n,
                          proposal.installments,
                          proposal.installmentAmountCents,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: detailSectionSpacing),
                  ProposalsSectionTitle(
                    title: l10n.proposalAdjustmentChangesTitle,
                  ),
                  ProposalChoiceCard(
                    options: ProposalAdjustmentField.values,
                    labelOf: (option) => adjustmentFieldLabel(l10n, option),
                    selected: field,
                    onSelected: (option) =>
                        cubit.changeForm(form.copyWith(field: option)),
                  ),
                  const SizedBox(height: detailSectionSpacing),
                  if (field != null) ...[
                    if (field != ProposalAdjustmentField.other) ...[
                      AdjustmentFieldEditor(
                        form: form,
                        field: field,
                        today: state.today,
                        price: price,
                        onChanged: cubit.changeForm,
                      ),
                      const SizedBox(height: detailSectionSpacing),
                    ],
                    AdjustmentNoteField(
                      controller: note,
                      isOnlyField: field == ProposalAdjustmentField.other,
                      length: form.note.length,
                      onChanged: (value) =>
                          cubit.changeForm(form.copyWith(note: value)),
                    ),
                    const SizedBox(height: detailSectionSpacing),
                  ],
                  VanepInlineNote(
                    text: l10n.proposalAdjustmentValidUntil(
                      proposal.version,
                      formatDayAndMonth(l10n, proposal.validUntil),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: VanepBottomBar(
              child: VanepPrimaryButton(
                label: l10n.proposalAdjustmentSend,
                leadingIcon: Icons.send_outlined,
                isLoading: state.isSending,
                onPressed: state.canSend ? cubit.send : null,
              ),
            ),
          ),
        );
      },
    );
  }
}

class AdjustmentNoteField extends StatelessWidget {
  const AdjustmentNoteField({
    required this.controller,
    required this.isOnlyField,
    required this.length,
    required this.onChanged,
    super.key,
  });

  final TextEditingController controller;

  // With "other", only the message says what changes.
  final bool isOnlyField;
  final int length;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepTextField(
      label: isOnlyField
          ? l10n.proposalAdjustmentOtherMessage
          : l10n.proposalAdjustmentMessage,
      controller: controller,
      isRequired: isOnlyField,
      labelTrailing: isOnlyField
          ? null
          : Text(
              l10n.proposalAdjustmentOptional,
              style: context.typography.cardSubtitle,
            ),
      hintText: l10n.proposalMessageHint,
      supportText: isOnlyField
          ? l10n.proposalAdjustmentMessageCounter(
              length,
              adjustmentNoteMaxLength,
            )
          : null,
      maxLength: adjustmentNoteMaxLength,
      minLines: 2,
      maxLines: 6,
      onChanged: onChanged,
    );
  }
}
