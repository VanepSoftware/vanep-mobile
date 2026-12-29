import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_leg_times_table.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_picker_pill.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_week.dart';

const weekDayChipHeight = 44.0;
const firstHomeboundTime = ClockTime(hour: 12, minute: 0);

String routeLegHint(AppLocalizations l10n, RouteLeg leg) {
  return switch (leg) {
    RouteLeg.outbound => l10n.weekEditorOutboundHint,
    RouteLeg.homebound => l10n.weekEditorHomeboundHint,
  };
}

Future<ClockTime?> pickClockTime(
  BuildContext context,
  ClockTime? current,
) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: timeOfDayOf(current),
  );
  if (picked == null) return null;
  return ClockTime(hour: picked.hour, minute: picked.minute);
}

// The week of one student: a card per leg with its time and its days, and the
// days that have another time.
class WeekScheduleEditor extends StatefulWidget {
  const WeekScheduleEditor({
    required this.item,
    required this.studentName,
    required this.onChanged,
    super.key,
  });

  final ProposalDraftItem item;
  final String studentName;
  final ValueChanged<ProposalDraftItem> onChanged;

  @override
  State<WeekScheduleEditor> createState() => WeekScheduleEditorState();
}

class WeekScheduleEditorState extends State<WeekScheduleEditor> {
  // Brings the time back when every day of a leg was taken out.
  final lastTimes = <RouteLeg, ClockTime>{};

  void toggleDay(RouteLeg leg, Weekday weekday) {
    final item = widget.item;
    if (item.mainTimeOf(leg) case final time?) lastTimes[leg] = time;
    if (item.isEnabled(weekday, leg)) {
      widget.onChanged(item.withLeg(weekday, leg, enabled: false));
      return;
    }
    final updated = item.withLeg(weekday, leg, enabled: true);
    final time = lastTimes[leg];
    widget.onChanged(
      time == null ? updated : updated.withTime(weekday, leg, time),
    );
  }

  Future<void> addDifferentDay() async {
    final updated = await showDifferentDaySheet(
      context,
      item: widget.item,
      studentName: widget.studentName,
    );
    if (updated != null) widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final item = widget.item;
    final differentDays = [
      for (final weekday in item.riddenDays)
        if (item.differentTimesOn(weekday).isNotEmpty) weekday,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final leg in RouteLeg.values) ...[
          if (leg != RouteLeg.values.first) const SizedBox(height: 10),
          LegWeekCard(
            leg: leg,
            item: item,
            onDayToggled: (weekday) => toggleDay(leg, weekday),
            onTimePicked: (time) =>
                widget.onChanged(item.withMainTime(leg, time)),
          ),
        ],
        for (final weekday in differentDays) ...[
          const SizedBox(height: 10),
          DifferentDayCard(
            weekday: weekday,
            times: item.differentTimesOn(weekday),
            onRemoved: () => widget.onChanged(item.withMainTimesOn(weekday)),
          ),
        ],
        if (item.riddenDays.length > 1 && item.hasAllTimes)
          Align(
            alignment: Alignment.centerLeft,
            child: VanepLinkButton(
              label: differentDays.isEmpty
                  ? l10n.weekEditorDifferentDay
                  : l10n.weekEditorAnotherDifferentDay,
              leadingIcon: differentDays.isEmpty ? Icons.more_time : Icons.add,
              onPressed: addDifferentDay,
            ),
          ),
      ],
    );
  }
}

class LegWeekCard extends StatelessWidget {
  const LegWeekCard({
    required this.leg,
    required this.item,
    required this.onDayToggled,
    required this.onTimePicked,
    super.key,
  });

  final RouteLeg leg;
  final ProposalDraftItem item;
  final ValueChanged<Weekday> onDayToggled;
  final ValueChanged<ClockTime> onTimePicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LegTimeRow(
            leg: leg,
            hint: routeLegHint(l10n, leg),
            time: item.mainTimeOf(leg),
            onTimePicked: item.daysOf(leg).isEmpty ? null : onTimePicked,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final weekday in item.weekColumns) ...[
                if (weekday != item.weekColumns.first) const SizedBox(width: 8),
                Expanded(
                  child: WeekDayChip(
                    weekday: weekday,
                    semanticsLabel: l10n.weekLegsCellLabel(
                      weekdayLabel(l10n, weekday),
                      routeLegLabel(l10n, leg),
                    ),
                    isSelected: item.isEnabled(weekday, leg),
                    onTap: item.isRequested(weekday, leg)
                        ? () => onDayToggled(weekday)
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class LegTimeRow extends StatelessWidget {
  const LegTimeRow({
    required this.leg,
    required this.hint,
    required this.time,
    required this.onTimePicked,
    this.isHighlighted = false,
    super.key,
  });

  final RouteLeg leg;
  final String hint;
  final ClockTime? time;

  // Null when no day has this leg.
  final ValueChanged<ClockTime>? onTimePicked;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final time = this.time;
    final onTimePicked = this.onTimePicked;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                routeLegLabel(l10n, leg),
                style: context.typography.cardTitle,
              ),
              Text(hint, style: context.typography.cardSubtitle),
            ],
          ),
        ),
        if (onTimePicked != null) ...[
          const SizedBox(width: 12),
          VanepPickerPill(
            label: time == null
                ? l10n.proposalComposerSetTime
                : formatShortClockTime(time),
            semanticsLabel: l10n.weekEditorTimeLabel(routeLegLabel(l10n, leg)),
            isHighlighted: isHighlighted || time == null,
            onTap: () async {
              final picked = await pickClockTime(
                context,
                time ?? (leg == RouteLeg.homebound ? firstHomeboundTime : null),
              );
              if (picked != null) onTimePicked(picked);
            },
          ),
        ],
      ],
    );
  }
}

class WeekDayChip extends StatelessWidget {
  const WeekDayChip({
    required this.weekday,
    required this.semanticsLabel,
    required this.isSelected,
    required this.onTap,
    this.isSolid = false,
    super.key,
  });

  final Weekday weekday;
  final String semanticsLabel;
  final bool isSelected;

  // Null for a day that cannot be chosen.
  final VoidCallback? onTap;

  // The one day a sheet is about, instead of one of many.
  final bool isSolid;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (background, foreground) = switch ((isSelected, isSolid)) {
      (true, true) => (palette.action, palette.onAction),
      (true, false) => (palette.actionSurface, palette.action),
      _ => (
        palette.surface,
        onTap == null ? palette.textMuted : palette.textSecondary,
      ),
    };
    return Semantics(
      button: true,
      toggled: isSelected,
      enabled: onTap != null,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: weekDayChipHeight,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  weekdayShortLabel(AppLocalizations.of(context)!, weekday),
                  style: context.typography.ratingLabel.copyWith(
                    fontSize: 14,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DifferentDayCard extends StatelessWidget {
  const DifferentDayCard({
    required this.weekday,
    required this.times,
    required this.onRemoved,
    super.key,
  });

  final Weekday weekday;
  final Map<RouteLeg, ClockTime> times;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepMenuCard(
      items: [
        VanepMenuItem(
          leading: const VanepMenuPlainIcon(Icons.more_time),
          label: weekdayLabel(l10n, weekday),
          subtitle: [
            for (final MapEntry(key: leg, value: time) in times.entries)
              l10n.weekEditorLegAtTime(
                routeLegLabel(l10n, leg),
                formatShortClockTime(time),
              ),
          ].join(' · '),
          trailing: IconButton(
            tooltip: l10n.weekEditorRemoveDifferentDay,
            icon: Icon(Icons.close, color: context.palette.textSecondary),
            onPressed: onRemoved,
          ),
        ),
      ],
    );
  }
}

// The updated week, or null when the person goes back.
Future<ProposalDraftItem?> showDifferentDaySheet(
  BuildContext context, {
  required ProposalDraftItem item,
  required String studentName,
}) {
  return showVanepSheet<ProposalDraftItem>(
    context: context,
    builder: (_) => DifferentDaySheet(item: item, studentName: studentName),
  );
}

class DifferentDaySheet extends StatefulWidget {
  const DifferentDaySheet({
    required this.item,
    required this.studentName,
    super.key,
  });

  final ProposalDraftItem item;
  final String studentName;

  @override
  State<DifferentDaySheet> createState() => DifferentDaySheetState();
}

class DifferentDaySheetState extends State<DifferentDaySheet> {
  Weekday? weekday;
  Map<RouteLeg, ClockTime> times = const {};

  void selectDay(Weekday selected) {
    setState(() {
      weekday = selected;
      times = {
        for (final leg in RouteLeg.values)
          leg: ?widget.item.timeOf(selected, leg),
      };
    });
  }

  void changeTime(RouteLeg leg, ClockTime time) {
    setState(() => times = {...times, leg: time});
  }

  String hintOf(AppLocalizations l10n, RouteLeg leg, ClockTime time) {
    final main = widget.item.mainTimeOf(leg);
    if (main == null || main == time) return routeLegHint(l10n, leg);
    return l10n.weekEditorOtherDays(formatShortClockTime(main));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final item = widget.item;
    final weekday = this.weekday;
    final updated = weekday == null ? item : item.withDayTimes(weekday, times);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 16),
            Text(
              l10n.weekEditorDifferentDay,
              style: context.typography.sheetTitle,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.weekEditorOnlyFor(widget.studentName),
              style: context.typography.cardSubtitle.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final day in item.riddenDays) ...[
                  if (day != item.riddenDays.first) const SizedBox(width: 8),
                  Expanded(
                    child: WeekDayChip(
                      weekday: day,
                      semanticsLabel: weekdayLabel(l10n, day),
                      isSelected: day == weekday,
                      isSolid: true,
                      onTap: () => selectDay(day),
                    ),
                  ),
                ],
              ],
            ),
            if (times.isNotEmpty) ...[
              const SizedBox(height: 18),
              VanepCard(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (final (index, MapEntry(key: leg, value: time))
                        in times.entries.indexed) ...[
                      if (index > 0)
                        Divider(height: 1, color: context.palette.divider),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: LegTimeRow(
                          leg: leg,
                          hint: hintOf(l10n, leg, time),
                          time: time,
                          isHighlighted: time != item.mainTimeOf(leg),
                          onTimePicked: (picked) => changeTime(leg, picked),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: VanepSecondaryButton(
                    label: l10n.proposalConfirmBack,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: VanepPrimaryButton(
                    label: l10n.weekEditorSave,
                    leadingIcon: Icons.check,
                    onPressed: updated == item
                        ? null
                        : () => Navigator.of(context).pop(updated),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
