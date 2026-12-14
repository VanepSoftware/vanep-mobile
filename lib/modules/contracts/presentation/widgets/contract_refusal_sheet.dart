import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/utf16_length_input_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_refusal_labels.dart';

// The sheet is the confirmation itself, with no second dialog.
class ContractRefusalSheet extends StatefulWidget {
  const ContractRefusalSheet({
    required this.viewer,
    required this.otherPartyName,
    super.key,
  });

  final ContractViewer viewer;

  // The full name of who gets the notice.
  final String otherPartyName;

  @override
  State<ContractRefusalSheet> createState() => ContractRefusalSheetState();
}

class ContractRefusalSheetState extends State<ContractRefusalSheet> {
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  void onStateChanged(BuildContext context, ContractRefusalState state) {
    final outcome = refusalOutcomeOf(state);
    if (outcome != null) Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ContractRefusalCubit>();
    return BlocConsumer<ContractRefusalCubit, ContractRefusalState>(
      listenWhen: (_, current) => refusalOutcomeOf(current) != null,
      listener: onStateChanged,
      builder: (context, state) {
        final serviceError = refusalErrorOf(l10n, state.failure);
        return PopScope(
          canPop: !state.isSending,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                10,
                20,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const VanepSheetHandle(),
                  const SizedBox(height: 16),
                  Text(
                    l10n.contractRefuse,
                    style: context.typography.sheetTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.reason == ContractRefusalReason.other
                        ? l10n.contractRefusalSubtitleOther(
                            widget.otherPartyName,
                          )
                        : l10n.contractRefusalSubtitle(widget.otherPartyName),
                    style: context.typography.cardSubtitle,
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<ContractRefusalReason>(
                    groupValue: state.reason,
                    onChanged: (reason) {
                      if (reason != null) cubit.chooseReason(reason);
                    },
                    child: Column(
                      children: [
                        for (final (index, reason)
                            in ContractRefusalReason.reasonsFor(widget.viewer)
                                .indexed) ...[
                          if (index > 0)
                            Divider(height: 1, color: context.palette.divider),
                          RadioListTile<ContractRefusalReason>(
                            value: reason,
                            enabled: !state.isSending,
                            contentPadding: EdgeInsets.zero,
                            activeColor: context.palette.action,
                            title: Text(
                              refusalReasonLabelOf(l10n, reason),
                              style: context.typography.body,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (state.reason == ContractRefusalReason.other) ...[
                    const SizedBox(height: 8),
                    VanepTextField(
                      label: l10n.contractRefusalNoteLabel,
                      controller: note,
                      enabled: !state.isSending,
                      isRequired: true,
                      inputFormatters: const [
                        Utf16LengthInputFormatter(contractRefusalNoteMaxLength),
                      ],
                      minLines: 3,
                      maxLines: 5,
                      supportText: l10n.contractRefusalNoteCounter(
                        state.note.length,
                        contractRefusalNoteMaxLength,
                      ),
                      errorText: refusalNoteErrorOf(l10n, state.failure),
                      onChanged: cubit.changeNote,
                    ),
                  ],
                  if (serviceError != null) ...[
                    const SizedBox(height: 12),
                    VanepNoticeBanner(
                      tone: VanepNoticeTone.danger,
                      icon: Icons.error_outline,
                      message: serviceError,
                    ),
                  ],
                  const SizedBox(height: 16),
                  VanepPrimaryButton(
                    label:
                        serviceError != null &&
                            state.failure !=
                                ContractRefusalFailure.reasonNotAllowed
                        ? l10n.contractRefusalRetry
                        : l10n.contractRefuse,
                    isDestructive: true,
                    isLoading: state.isSending,
                    onPressed: state.canSend ? cubit.send : null,
                  ),
                  const SizedBox(height: 8),
                  VanepSecondaryButton(
                    label: l10n.contractRefusalBack,
                    onPressed: state.isSending
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// The errors that keep the sheet open, with the choice kept.
String? refusalErrorOf(AppLocalizations l10n, ContractRefusalFailure? failure) {
  return switch (failure) {
    ContractRefusalFailure.providerUnavailable =>
      l10n.contractRefusalUnavailable,
    ContractRefusalFailure.reasonNotAllowed =>
      l10n.contractRefusalReasonNotAllowed,
    ContractRefusalFailure.network => l10n.contractRefusalNoConnection,
    ContractRefusalFailure.unexpected => l10n.contractRefusalError,
    _ => null,
  };
}

String? refusalNoteErrorOf(
  AppLocalizations l10n,
  ContractRefusalFailure? failure,
) {
  return switch (failure) {
    ContractRefusalFailure.noteRequired => l10n.contractRefusalNoteRequired,
    ContractRefusalFailure.noteTooLong => l10n.contractRefusalNoteTooLong(
      contractRefusalNoteMaxLength,
    ),
    _ => null,
  };
}
