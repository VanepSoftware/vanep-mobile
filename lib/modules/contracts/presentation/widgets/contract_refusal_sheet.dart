import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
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
  const ContractRefusalSheet({required this.viewer, super.key});

  final ContractViewer viewer;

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
                    refusalSubtitleOf(l10n, widget.viewer, state.reason),
                    style: context.typography.cardSubtitle,
                  ),
                  const SizedBox(height: 16),
                  ContractRefusalReasons(
                    viewer: widget.viewer,
                    chosen: state.reason,
                    onChosen: state.isSending ? null : cubit.chooseReason,
                  ),
                  if (state.reason == ContractRefusalReason.other) ...[
                    const SizedBox(height: 16),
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
                    const SizedBox(height: 16),
                    VanepNoticeBanner(
                      tone: VanepNoticeTone.danger,
                      title:
                          state.failure ==
                              ContractRefusalFailure.providerUnavailable
                          ? l10n.contractRefusalFailedTitle
                          : null,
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
                    neutralWhenDisabled: true,
                    isLoading: state.isSending,
                    onPressed: state.canSend ? cubit.send : null,
                  ),
                  const SizedBox(height: 10),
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

class ContractRefusalReasons extends StatelessWidget {
  const ContractRefusalReasons({
    required this.viewer,
    required this.chosen,
    required this.onChosen,
    super.key,
  });

  final ContractViewer viewer;
  final ContractRefusalReason? chosen;
  final ValueChanged<ContractRefusalReason>? onChosen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return Material(
      color: palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        side: BorderSide(color: palette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: RadioGroup<ContractRefusalReason>(
        groupValue: chosen,
        onChanged: (reason) {
          if (reason != null) onChosen?.call(reason);
        },
        child: Column(
          children: [
            for (final (index, reason) in ContractRefusalReason.reasonsFor(
              viewer,
            ).indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: palette.divider,
                ),
              RadioListTile<ContractRefusalReason>(
                value: reason,
                enabled: onChosen != null,
                dense: true,
                controlAffinity: ListTileControlAffinity.trailing,
                contentPadding: const EdgeInsets.only(left: 14, right: 4),
                activeColor: palette.action,
                title: Text(
                  refusalReasonLabelOf(l10n, reason),
                  style: context.typography.fieldLabel,
                ),
              ),
            ],
          ],
        ),
      ),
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
