import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_picker_pill.dart';
import 'package:vanep_mobile/core/ui/vanep_segmented_control.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_value_fields.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/week_schedule_editor.dart';

// The field of the chosen adjustment, with what the proposal has today.
class AdjustmentFieldEditor extends StatelessWidget {
  const AdjustmentFieldEditor({
    required this.form,
    required this.field,
    required this.today,
    required this.price,
    required this.onChanged,
    super.key,
  });

  final ProposalAdjustmentForm form;
  final ProposalAdjustmentField field;
  final DateTime today;
  final TextEditingController price;
  final ValueChanged<ProposalAdjustmentForm> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final proposal = form.proposal;
    return switch (field) {
      ProposalAdjustmentField.price => ProposalFieldCard(
        label: l10n.proposalAdjustmentNewPrice,
        hint: l10n.proposalAdjustmentTodayPrice(
          formatMoney(l10n, proposal.installmentAmountCents),
        ),
        isRequired: true,
        control: ProposalAmountField(
          controller: price,
          semanticsLabel: l10n.proposalAdjustmentNewPrice,
          onChanged: (cents) =>
              onChanged(form.copyWith(installmentAmountCents: () => cents)),
        ),
      ),
      ProposalAdjustmentField.installments => ProposalFieldCard(
        label: l10n.negotiationAdjustmentFieldInstallments,
        hint: l10n.proposalAdjustmentToday(
          l10n.installmentsCount(proposal.installments),
        ),
        isRequired: true,
        control: ProposalInstallmentsStepper(
          installments: form.installments,
          onChanged: (installments) =>
              onChanged(form.copyWith(installments: installments)),
        ),
      ),
      ProposalAdjustmentField.schedule => AdjustmentWeekField(
        form: form,
        onChanged: onChanged,
      ),
      ProposalAdjustmentField.period => AdjustmentPeriodField(
        form: form,
        today: today,
        onChanged: onChanged,
      ),
      ProposalAdjustmentField.other => const SizedBox.shrink(),
    };
  }
}

class AdjustmentWeekField extends StatefulWidget {
  const AdjustmentWeekField({
    required this.form,
    required this.onChanged,
    super.key,
  });

  final ProposalAdjustmentForm form;
  final ValueChanged<ProposalAdjustmentForm> onChanged;

  @override
  State<AdjustmentWeekField> createState() => AdjustmentWeekFieldState();
}

class AdjustmentWeekFieldState extends State<AdjustmentWeekField> {
  int selected = 0;

  String nameOf(ProposalDraftItem week) {
    return widget.form.proposal.items
        .firstWhere((item) => item.dependentToken == week.dependentToken)
        .dependentFirstName;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final form = widget.form;
    final week = form.weeks[selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanepFieldLabel(
          label: l10n.proposalAdjustmentNewSchedule,
          isRequired: true,
        ),
        const SizedBox(height: 8),
        if (form.weeks.length > 1) ...[
          VanepSegmentedControl(
            segments: [
              for (final (index, week) in form.weeks.indexed)
                VanepSegment(value: index, label: nameOf(week)),
            ],
            selected: selected,
            onSelected: (index) => setState(() => selected = index),
          ),
          const SizedBox(height: 10),
        ],
        WeekScheduleEditor(
          key: ValueKey(week.dependentToken),
          item: week,
          studentName: nameOf(week),
          onChanged: (changed) => widget.onChanged(form.withWeek(changed)),
        ),
        if (form.hasStudentWithoutLeg)
          AdjustmentFieldError(
            text: l10n.proposalComposerErrorStudentWithoutLeg,
          ),
      ],
    );
  }
}

class AdjustmentPeriodField extends StatelessWidget {
  const AdjustmentPeriodField({
    required this.form,
    required this.today,
    required this.onChanged,
    super.key,
  });

  final ProposalAdjustmentForm form;
  final DateTime today;
  final ValueChanged<ProposalAdjustmentForm> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = periodErrorLabel(l10n, form.periodErrorsOn(today));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanepFieldLabel(
          label: l10n.proposalAdjustmentNewPeriod,
          isRequired: true,
        ),
        const SizedBox(height: 8),
        VanepCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              AdjustmentDateRow(
                label: l10n.proposalComposerStartsOn,
                date: form.startsOn,
                current: form.proposal.startsOn,
                firstDate: today,
                lastDate: addCalendarMonths(today, proposalMaxPeriodMonths),
                onPicked: (date) => onChanged(form.copyWith(startsOn: date)),
              ),
              Divider(height: 1, color: context.palette.divider),
              AdjustmentDateRow(
                label: l10n.proposalComposerEndsOn,
                date: form.endsOn,
                current: form.proposal.endsOn,
                firstDate: DateTime(
                  form.startsOn.year,
                  form.startsOn.month,
                  form.startsOn.day + 1,
                ),
                lastDate: addCalendarMonths(
                  form.startsOn,
                  proposalMaxPeriodMonths,
                ),
                onPicked: (date) => onChanged(form.copyWith(endsOn: date)),
              ),
            ],
          ),
        ),
        if (error != null) AdjustmentFieldError(text: error),
      ],
    );
  }
}

String? periodErrorLabel(
  AppLocalizations l10n,
  Set<ProposalDraftError> errors,
) {
  return switch (errors.firstOrNull) {
    ProposalDraftError.startDateInPast => l10n.proposalComposerErrorStartInPast,
    ProposalDraftError.endNotAfterStart =>
      l10n.proposalComposerErrorEndNotAfterStart,
    ProposalDraftError.periodTooLong => l10n.proposalComposerErrorPeriodTooLong(
      proposalMaxPeriodMonths,
    ),
    _ => null,
  };
}

class AdjustmentDateRow extends StatelessWidget {
  const AdjustmentDateRow({
    required this.label,
    required this.date,
    required this.current,
    required this.firstDate,
    required this.lastDate,
    required this.onPicked,
    super.key,
  });

  final String label;
  final DateTime date;

  // In the proposal, shown once the date is another one.
  final DateTime current;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onPicked;

  Future<void> pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date.isBefore(firstDate)
          ? firstDate
          : date.isAfter(lastDate)
          ? lastDate
          : date,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VanepFieldLabel(label: label),
                if (date != current) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.proposalAdjustmentToday(
                      formatDayAndShortMonth(l10n, current),
                    ),
                    style: context.typography.cardSubtitle,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          VanepPickerPill(
            label: formatDayAndShortMonth(l10n, date),
            semanticsLabel: label,
            onTap: () => pickDate(context),
          ),
        ],
      ),
    );
  }
}

class AdjustmentFieldError extends StatelessWidget {
  const AdjustmentFieldError({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: context.typography.cardSubtitle.copyWith(
            color: context.palette.dangerText,
          ),
        ),
      ),
    );
  }
}
