import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

const studentDetailSectionSpacing = 20.0;

const studentLegChipWidth = 92.0;

const studentLegChipHeight = 32.0;

const studentLegChipTallHeight = 44.0;

class VanepStudentPlace extends Equatable {
  const VanepStudentPlace({required this.title, this.details});

  final String title;

  final String? details;

  @override
  List<Object?> get props => [title, details];
}

class VanepStudentInfo extends Equatable {
  const VanepStudentInfo({required this.label, required this.values});

  final String label;

  final List<String> values;

  @override
  List<Object?> get props => [label, values];
}

// The outbound time is the pickup at home; the homebound one is when the van
// leaves the school.
class VanepStudentDay extends Equatable {
  const VanepStudentDay({
    required this.weekday,
    this.shiftLabel,
    this.hasOutbound = false,
    this.hasHomebound = false,
    this.outboundTime,
    this.homeboundTime,
    this.lockedLegs = const {},
  });

  final Weekday weekday;

  final String? shiftLabel;

  final bool hasOutbound;

  final bool hasHomebound;

  final ClockTime? outboundTime;

  final ClockTime? homeboundTime;

  // Legs that cannot be chosen, such as those already under contract.
  final Set<RouteLeg> lockedLegs;

  bool isLocked(RouteLeg leg) => lockedLegs.contains(leg);

  bool hasLeg(RouteLeg leg) {
    return switch (leg) {
      RouteLeg.outbound => hasOutbound,
      RouteLeg.homebound => hasHomebound,
    };
  }

  ClockTime? timeOf(RouteLeg leg) {
    if (!hasLeg(leg)) return null;
    return switch (leg) {
      RouteLeg.outbound => outboundTime,
      RouteLeg.homebound => homeboundTime,
    };
  }

  @override
  List<Object?> get props => [
    weekday,
    shiftLabel,
    hasOutbound,
    hasHomebound,
    outboundTime,
    homeboundTime,
    lockedLegs,
  ];
}

class VanepStudentDetailContent extends Equatable {
  const VanepStudentDetailContent({
    required this.name,
    required this.seed,
    this.ageLabel,
    this.school,
    this.pickup,
    this.pickupRows = const [],
    this.pickupNote,
    this.days = const [],
    this.daysNote,
    this.lockedNote,
  });

  final String name;

  final String seed;

  final String? ageLabel;

  final VanepStudentPlace? school;

  final VanepStudentPlace? pickup;

  final List<VanepStudentInfo> pickupRows;

  final String? pickupNote;

  final List<VanepStudentDay> days;

  final String? daysNote;

  // Shown under the days, with a lock, when some legs are locked.
  final String? lockedNote;

  VanepStudentDay? dayOn(Weekday weekday) {
    for (final day in days) {
      if (day.weekday == weekday) return day;
    }
    return null;
  }

  bool get hasLegTimes {
    return days.any(
      (day) => day.outboundTime != null || day.homeboundTime != null,
    );
  }

  @override
  List<Object?> get props => [
    name,
    seed,
    ageLabel,
    school,
    pickup,
    pickupRows,
    pickupNote,
    days,
    daysNote,
    lockedNote,
  ];
}

VanepMenuItem studentMenuItem({
  required String name,
  required String seed,
  String? subtitle,
  String? warningSubtitle,
  VoidCallback? onTap,
}) {
  return VanepMenuItem(
    label: name,
    leading: VanepInitialAvatar(name: name, seed: seed),
    subtitle: subtitle,
    warningSubtitle: warningSubtitle,
    trailing: onTap == null ? const SizedBox.shrink() : null,
    onTap: onTap,
  );
}

class VanepStudentsSection extends StatelessWidget {
  const VanepStudentsSection({
    required this.title,
    required this.items,
    super.key,
  });

  final String title;
  final List<VanepMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return VanepSection(
      title: title,
      child: VanepMenuCard(items: items),
    );
  }
}

Future<void> openStudentDetail(
  BuildContext context, {
  required String title,
  required String caption,
  required VanepStudentDetailContent content,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => VanepStudentDetailPage(
        title: title,
        caption: caption,
        body: VanepStudentDetailBody(content: content),
      ),
    ),
  );
}

class VanepStudentDetailPage extends StatelessWidget {
  const VanepStudentDetailPage({
    required this.title,
    required this.caption,
    required this.body,
    this.bottomBar,
    super.key,
  });

  final String title;
  final String caption;
  final Widget body;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: title, caption: caption),
      body: body,
      bottomNavigationBar: bottomBar,
    );
  }
}

class VanepStudentDetailBody extends StatelessWidget {
  const VanepStudentDetailBody({
    required this.content,
    this.onLegToggled,
    super.key,
  });

  final VanepStudentDetailContent content;
  final void Function(Weekday weekday, RouteLeg leg)? onLegToggled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final school = content.school;
    final pickup = content.pickup;
    final pickupNote = content.pickupNote;
    final lockedNote = content.lockedNote;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        VanepStudentHeaderCard(
          name: content.name,
          seed: content.seed,
          ageLabel: content.ageLabel,
        ),
        if (school != null) ...[
          const SizedBox(height: studentDetailSectionSpacing),
          VanepSection(
            title: l10n.studentDetailSchoolTitle,
            child: VanepStudentPlaceCard(
              icon: Icons.school_outlined,
              place: school,
            ),
          ),
        ],
        if (pickup != null) ...[
          const SizedBox(height: studentDetailSectionSpacing),
          VanepSection(
            title: l10n.studentDetailPickupTitle,
            child: VanepStudentPlaceCard(
              icon: Icons.home_outlined,
              place: pickup,
              rows: content.pickupRows,
            ),
          ),
          if (pickupNote != null) ...[
            const SizedBox(height: 10),
            VanepInlineNote(text: pickupNote),
          ],
        ],
        const SizedBox(height: studentDetailSectionSpacing),
        VanepSection(
          title: l10n.studentDetailDaysTitle,
          note: content.daysNote,
          child: VanepStudentDaysCard(
            content: content,
            onLegToggled: onLegToggled,
          ),
        ),
        if (lockedNote != null) ...[
          const SizedBox(height: 10),
          VanepInlineNote(text: lockedNote, icon: Icons.lock_outline),
        ],
      ],
    );
  }
}

class VanepStudentHeaderCard extends StatelessWidget {
  const VanepStudentHeaderCard({
    required this.name,
    required this.seed,
    this.ageLabel,
    super.key,
  });

  final String name;
  final String seed;
  final String? ageLabel;

  @override
  Widget build(BuildContext context) {
    final ageLabel = this.ageLabel;
    return VanepCard(
      child: Row(
        children: [
          VanepInitialAvatar(name: name, seed: seed, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: context.typography.cardTitle),
                if (ageLabel != null)
                  Text(ageLabel, style: context.typography.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VanepStudentPlaceCard extends StatelessWidget {
  const VanepStudentPlaceCard({
    required this.icon,
    required this.place,
    this.rows = const [],
    super.key,
  });

  final IconData icon;
  final VanepStudentPlace place;
  final List<VanepStudentInfo> rows;

  @override
  Widget build(BuildContext context) {
    final details = place.details;
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.palette.actionSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: context.palette.action),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.title, style: context.typography.cardTitle),
                    if (details != null && details.isNotEmpty)
                      Text(details, style: context.typography.cardSubtitle),
                  ],
                ),
              ),
            ],
          ),
          if (rows.isNotEmpty) ...[
            Divider(height: 24, color: context.palette.divider),
            for (final row in rows)
              VanepInfoRow(label: row.label, values: row.values),
          ],
        ],
      ),
    );
  }
}

class VanepStudentDaysCard extends StatelessWidget {
  const VanepStudentDaysCard({
    required this.content,
    this.onLegToggled,
    super.key,
  });

  final VanepStudentDetailContent content;
  final void Function(Weekday weekday, RouteLeg leg)? onLegToggled;

  @override
  Widget build(BuildContext context) {
    final chipHeight = onLegToggled != null || content.hasLegTimes
        ? studentLegChipTallHeight
        : studentLegChipHeight;
    return VanepCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final weekday in Weekday.values) ...[
            if (weekday != Weekday.values.first)
              Divider(height: 1, color: context.palette.divider),
            VanepStudentDayRow(
              weekday: weekday,
              day: content.dayOn(weekday),
              chipHeight: chipHeight,
              onLegToggled: onLegToggled,
            ),
          ],
        ],
      ),
    );
  }
}

class VanepStudentDayRow extends StatelessWidget {
  const VanepStudentDayRow({
    required this.weekday,
    this.day,
    this.chipHeight = studentLegChipHeight,
    this.onLegToggled,
    super.key,
  });

  final Weekday weekday;
  final VanepStudentDay? day;
  final double chipHeight;
  final void Function(Weekday weekday, RouteLeg leg)? onLegToggled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final day = this.day;
    final dayName = weekdayLabel(l10n, weekday);
    final shiftLabel = day?.shiftLabel;
    final onLegToggled = this.onLegToggled;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dayName, style: context.typography.cardTitle),
                if (shiftLabel != null)
                  Text(shiftLabel, style: context.typography.cardSubtitle),
              ],
            ),
          ),
          if (day == null)
            SizedBox(
              width: studentLegChipWidth * 2 + 8,
              child: Semantics(
                label: l10n.studentDetailNoClass(dayName),
                excludeSemantics: true,
                child: Icon(
                  Icons.do_not_disturb_on_outlined,
                  size: 20,
                  color: context.palette.textMuted,
                ),
              ),
            )
          else
            for (final leg in RouteLeg.values) ...[
              if (leg != RouteLeg.values.first) const SizedBox(width: 8),
              if (day.isLocked(leg))
                VanepStudentLockedLeg(
                  dayName: dayName,
                  leg: leg,
                  height: chipHeight,
                )
              else if (onLegToggled == null && !day.hasLeg(leg))
                VanepStudentNoLeg(
                  dayName: dayName,
                  leg: leg,
                  height: chipHeight,
                )
              else
                VanepStudentLegChip(
                  dayName: dayName,
                  leg: leg,
                  time: day.timeOf(leg),
                  isSelected: day.hasLeg(leg),
                  height: chipHeight,
                  onTap: onLegToggled == null
                      ? null
                      : () => onLegToggled(weekday, leg),
                ),
            ],
        ],
      ),
    );
  }
}

class VanepStudentNoLeg extends StatelessWidget {
  const VanepStudentNoLeg({
    required this.dayName,
    required this.leg,
    this.height = studentLegChipHeight,
    super.key,
  });

  final String dayName;
  final RouteLeg leg;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      container: true,
      label: l10n.studentDetailNoLeg(
        dayName,
        routeLegLabel(l10n, leg).toLowerCase(),
      ),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints.tightFor(width: studentLegChipWidth)
            .copyWith(minHeight: height),
        child: Center(
          child: Text(
            l10n.profileFieldEmpty,
            style: context.typography.cardSubtitle.copyWith(
              color: context.palette.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class VanepStudentLockedLeg extends StatelessWidget {
  const VanepStudentLockedLeg({
    required this.dayName,
    required this.leg,
    this.height = studentLegChipHeight,
    super.key,
  });

  final String dayName;
  final RouteLeg leg;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final label = routeLegLabel(l10n, leg);
    final style = context.typography.cardSubtitle.copyWith(
      color: context.palette.textSecondary,
      fontWeight: FontWeight.w700,
    );
    return Semantics(
      container: true,
      label: l10n.studentDetailLockedLeg(dayName, label.toLowerCase()),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints.tightFor(width: studentLegChipWidth)
              .copyWith(minHeight: height),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 15,
                color: context.palette.textSecondary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class VanepStudentLegChip extends StatelessWidget {
  const VanepStudentLegChip({
    required this.dayName,
    required this.leg,
    required this.isSelected,
    this.time,
    this.height = studentLegChipHeight,
    this.onTap,
    super.key,
  });

  final String dayName;
  final RouteLeg leg;
  final bool isSelected;
  final ClockTime? time;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final label = routeLegLabel(l10n, leg);
    final time = this.time;
    final timeLabel = time == null ? null : formatClockTime(time);
    final foreground = isSelected
        ? context.palette.action
        : context.palette.textMuted;
    final labelStyle = context.typography.cardSubtitle.copyWith(
      color: foreground,
      fontWeight: FontWeight.w700,
    );
    final onTap = this.onTap;
    return Semantics(
      label: timeLabel == null
          ? l10n.weekLegsCellLabel(dayName, label)
          : l10n.studentDetailLegTimeLabel(dayName, label, timeLabel),
      toggled: onTap != null ? isSelected : null,
      selected: onTap == null ? isSelected : null,
      button: onTap != null ? true : null,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isSelected
            ? context.palette.actionSurface
            : context.palette.surface,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: BoxConstraints.tightFor(width: studentLegChipWidth)
                .copyWith(minHeight: height),
            child: timeLabel != null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle.copyWith(fontSize: 11),
                      ),
                      Text(
                        timeLabel,
                        style: context.typography.ratingLabel.copyWith(
                          color: foreground,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isSelected) ...[
                        Icon(Icons.check, size: 15, color: foreground),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: labelStyle,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
