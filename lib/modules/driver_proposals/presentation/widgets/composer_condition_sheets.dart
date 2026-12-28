import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_input_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_picker_pill.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/proposal_composer_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_choice_card.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_value_fields.dart';

typedef ProposalPeriod = ({DateTime startsOn, DateTime endsOn});

// A null fee is a choice too, so the sheet answers with a record.
typedef EnrollmentFee = ({int? cents});

const dueDaysPerRow = 7;
const dueDayRowHeight = 44.0;
const dueDayCircleSize = 36.0;

// The buttons of every sheet of the conditions.
class ComposerSheetLayout extends StatelessWidget {
  const ComposerSheetLayout({
    required this.title,
    required this.onSave,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepSheetLayout(
      title: title,
      subtitle: subtitle,
      secondaryLabel: l10n.clientProposalsCancelKeep,
      onSecondary: () => Navigator.of(context).pop(),
      primaryLabel: l10n.proposalComposerSave,
      primaryIcon: Icons.check,
      onPrimary: onSave,
      children: [child],
    );
  }
}

class PeriodSheet extends StatefulWidget {
  const PeriodSheet({
    required this.today,
    required this.startsOn,
    required this.endsOn,
    super.key,
  });

  final DateTime today;
  final DateTime? startsOn;
  final DateTime? endsOn;

  @override
  State<PeriodSheet> createState() => PeriodSheetState();
}

class PeriodSheetState extends State<PeriodSheet> {
  late DateTime? startsOn = widget.startsOn;
  late DateTime? endsOn = widget.endsOn;

  Future<DateTime?> pickDate(DateTime? current, {required DateTime firstDate}) {
    final initialDate = current == null || current.isBefore(firstDate)
        ? firstDate
        : current;
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(widget.today.year + 5, 12, 31),
    );
  }

  Future<void> pickStart() async {
    final picked = await pickDate(startsOn, firstDate: widget.today);
    if (picked != null && mounted) setState(() => startsOn = picked);
  }

  Future<void> pickEnd() async {
    final picked = await pickDate(endsOn, firstDate: startsOn ?? widget.today);
    if (picked != null && mounted) setState(() => endsOn = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final startsOn = this.startsOn;
    final endsOn = this.endsOn;
    final errors = findPeriodErrors(startsOn, endsOn, today: widget.today);
    return ComposerSheetLayout(
      title: l10n.proposalConditionPeriod,
      onSave: startsOn == null || endsOn == null || errors.isNotEmpty
          ? null
          : () =>
                Navigator.of(context)
                    .pop<ProposalPeriod>((startsOn: startsOn, endsOn: endsOn)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, date, onTap) in [
            (l10n.proposalComposerStartsOn, startsOn, pickStart),
            (l10n.proposalComposerEndsOn, endsOn, pickEnd),
          ]) ...[
            ProposalFieldCard(
              label: label,
              control: VanepPickerPill(
                label: date == null
                    ? l10n.proposalComposerChoose
                    : formatCalendarDate(l10n, date),
                semanticsLabel: label,
                isHighlighted: date == null,
                onTap: onTap,
              ),
            ),
            const SizedBox(height: 10),
          ],
          for (final error in proposalDraftErrorLabels(l10n, errors))
            Text(
              error,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.dangerText,
              ),
            ),
        ],
      ),
    );
  }
}

class DueDaySheet extends StatefulWidget {
  const DueDaySheet({required this.dueDay, super.key});

  final int? dueDay;

  @override
  State<DueDaySheet> createState() => DueDaySheetState();
}

class DueDaySheetState extends State<DueDaySheet> {
  late int? dueDay = widget.dueDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ComposerSheetLayout(
      title: l10n.proposalDetailDueDay,
      subtitle: l10n.proposalComposerDueDayHint,
      onSave: dueDay == null ? null : () => Navigator.of(context).pop(dueDay),
      child: Column(
        children: [
          for (
            var first = 1;
            first <= proposalMaxDueDay;
            first += dueDaysPerRow
          )
            Row(
              children: [
                for (var day = first; day < first + dueDaysPerRow; day++)
                  Expanded(
                    child: day > proposalMaxDueDay
                        ? const SizedBox.shrink()
                        : DueDayOption(
                            day: day,
                            isSelected: day == dueDay,
                            onTap: () => setState(() => dueDay = day),
                          ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class DueDayOption extends StatelessWidget {
  const DueDayOption({
    required this.day,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final int day;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      label: l10n.proposalComposerDueDayOption(day),
      onTap: onTap,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: dueDayCircleSize / 2,
        child: SizedBox(
          height: dueDayRowHeight,
          child: Center(
            child: Container(
              width: dueDayCircleSize,
              height: dueDayCircleSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? palette.action : null,
              ),
              child: Text(
                '$day',
                style: context.typography.fieldLabel.copyWith(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? palette.onAction : palette.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EnrollmentFeeSheet extends StatefulWidget {
  const EnrollmentFeeSheet({required this.cents, super.key});

  final int? cents;

  @override
  State<EnrollmentFeeSheet> createState() => EnrollmentFeeSheetState();
}

class EnrollmentFeeSheetState extends State<EnrollmentFeeSheet> {
  late int? cents = widget.cents;
  TextEditingController? amount;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cents = widget.cents;
    amount ??= TextEditingController(
      text: cents == null
          ? ''
          : formatMoneyInput(AppLocalizations.of(context)!.localeName, cents),
    );
  }

  @override
  void dispose() {
    amount?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ComposerSheetLayout(
      title: l10n.proposalDetailEnrollmentFee,
      subtitle: l10n.proposalComposerFeeHint,
      onSave: () => Navigator.of(context).pop<EnrollmentFee>((cents: cents)),
      child: ProposalFieldCard(
        label: l10n.proposalDetailEnrollmentFee,
        control: ProposalAmountField(
          controller: amount!,
          semanticsLabel: l10n.proposalDetailEnrollmentFee,
          onChanged: (value) => cents = value,
        ),
      ),
    );
  }
}

class PolicySheet<T> extends StatefulWidget {
  const PolicySheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.labelOf,
    super.key,
  });

  final String title;
  final List<T> options;
  final T selected;
  final String Function(T option) labelOf;

  @override
  State<PolicySheet<T>> createState() => PolicySheetState<T>();
}

class PolicySheetState<T> extends State<PolicySheet<T>> {
  late T selected = widget.selected;

  @override
  Widget build(BuildContext context) {
    return ComposerSheetLayout(
      title: widget.title,
      onSave: () => Navigator.of(context).pop(selected),
      child: ProposalChoiceCard(
        options: widget.options,
        labelOf: widget.labelOf,
        selected: selected,
        onSelected: (option) => setState(() => selected = option),
      ),
    );
  }
}
