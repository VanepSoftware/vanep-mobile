import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/core/ui/vanep_adaptive_row.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/today_section.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/van_day.dart';
import 'package:vanep_mobile/modules/client_home/presentation/formatters/client_home_labels.dart';
import 'package:vanep_mobile/modules/client_home/presentation/widgets/home_building_blocks.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

String vanTitle(AppLocalizations l10n, VanDay van) {
  return l10n.clientHomeVanTitle(van.driverName, formatShift(l10n, van.shift));
}

String vanSubtitle(AppLocalizations l10n, VanDay van) {
  final departure = formatTimeOfDay(l10n, van.departureAt);
  final model = van.vehicleModel;
  final plate = van.plate;
  if (model == null || plate == null) {
    return l10n.clientHomeVanSubtitleNoVehicle(departure);
  }
  return l10n.clientHomeVanSubtitle(model, plate, departure);
}

List<String> riderNames(VanDay van) =>
    van.riders.map((rider) => rider.name).toList();

class VanDayCard extends StatelessWidget {
  const VanDayCard({required this.van, super.key});

  final VanDay van;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final stopChange = van.stopChange;

    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VanepAvatarStack(
                names: riderNames(van),
                dimmedNames: {for (final rider in van.absentRiders) rider.name},
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vanTitle(l10n, van),
                      style: context.typography.cardTitle,
                    ),
                    Text(
                      vanSubtitle(l10n, van),
                      style: context.typography.cardSubtitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: 28, color: context.palette.divider),
          VanScheduleRow(schedule: van.schedule),
          Divider(height: 28, color: context.palette.divider),
          for (final rider in van.absentRiders)
            VanNoticeRow(
              icon: Icons.event_busy_outlined,
              iconColor: context.palette.warning,
              text: l10n.clientHomeNotGoingToday(rider.name),
              actionLabel: l10n.clientHomeUndo,
              onAction: () => openUnavailableFeature(
                context,
                l10n.clientHomeShortcutReportAbsence,
              ),
            ),
          if (stopChange != null)
            VanNoticeRow(
              icon: Icons.edit_location_alt_outlined,
              iconColor: context.palette.action,
              text: formatStopChange(l10n, stopChange),
            ),
          const SizedBox(height: 10),
          VanepButtonRow(
            buttons: [
              VanepSecondaryButton(
                label: l10n.clientHomeNotGoingTodayAction,
                icon: Icons.event_busy_outlined,
                onPressed: () => openUnavailableFeature(
                  context,
                  l10n.clientHomeShortcutReportAbsence,
                ),
              ),
              VanepSecondaryButton(
                label: l10n.clientHomeTalkTo(van.driverName),
                icon: Icons.chat_bubble_outline,
                onPressed: () => openUnavailableFeature(
                  context,
                  l10n.clientHomeTalkTo(van.driverName),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class VanScheduleRow extends StatelessWidget {
  const VanScheduleRow({required this.schedule, super.key});

  final VanSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final boarding = ScheduleCell(
      label: l10n.clientHomeBoarding,
      value: formatOptionalTimeWindow(
        l10n,
        schedule.boardingStartAt,
        schedule.boardingEndAt,
      ),
    );
    final arrival = ScheduleCell(
      label: l10n.clientHomeArrival,
      value: formatOptionalTimeOfDay(l10n, schedule.schoolArrivalAt),
    );
    final departure = ScheduleCell(
      label: l10n.clientHomeDeparture,
      value: formatOptionalTimeOfDay(l10n, schedule.schoolDepartureAt),
    );
    if (context.usesLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [boarding, arrival, departure],
      );
    }
    return Row(
      children: [
        Expanded(flex: 4, child: boarding),
        Expanded(flex: 3, child: arrival),
        Expanded(flex: 3, child: departure),
      ],
    );
  }
}

class ScheduleCell extends StatelessWidget {
  const ScheduleCell({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.typography.cardSubtitle),
        const SizedBox(height: 2),
        Text(value, style: context.typography.cardTitle),
      ],
    );
  }
}

class VanNoticeRow extends StatelessWidget {
  const VanNoticeRow({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: VanepAdaptiveRow(
              main: Text(text, style: context.typography.body),
              trailing: label == null
                  ? const SizedBox.shrink()
                  : TextButton(
                      onPressed: onAction,
                      child: Text(label, style: context.typography.linkAction),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class VanDayRow extends StatelessWidget {
  const VanDayRow({required this.van, super.key});

  final VanDay van;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final names = van.presentRiders.map((rider) => rider.name).toList();
    return HomeRowsCard(
      rows: [
        HomeRowTile(
          leading: names.length == 1
              ? VanepPersonAvatar(name: names.single)
              : VanepAvatarStack(names: names),
          title: vanTitle(l10n, van),
          subtitle: l10n.clientHomeVanRowSubtitle(
            joinNames(l10n, names),
            formatTimeOfDay(
              l10n,
              van.schedule.boardingStartAt ?? van.departureAt,
            ),
          ),
          onTap: () => openUnavailableFeature(context, vanTitle(l10n, van)),
        ),
      ],
    );
  }
}

String noRouteReasonSentence(AppLocalizations l10n, ChildWithoutRoute child) {
  return switch (child.reason) {
    NoRouteReason.goesWithGuardian => l10n.clientHomeGoesWithGuardian(
      child.name,
    ),
    NoRouteReason.noVanYet => l10n.clientHomeStillWithoutVan(child.name),
  };
}

String noRouteReasonForSingleChild(
  AppLocalizations l10n,
  ChildWithoutRoute child,
) {
  return switch (child.reason) {
    NoRouteReason.goesWithGuardian => l10n.clientHomeGoesWithGuardianSingle,
    NoRouteReason.noVanYet => l10n.clientHomeStillWithoutVanSingle,
  };
}

class ChildrenWithoutRouteRow extends StatelessWidget {
  const ChildrenWithoutRouteRow({required this.children, super.key});

  final List<ChildWithoutRoute> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final names = children.map((child) => child.name).toList();
    final single = children.length == 1 ? children.single : null;

    return HomeRowsCard(
      rows: [
        HomeRowTile(
          leading: single != null
              ? VanepPersonAvatar(name: single.name)
              : VanepAvatarStack(names: names),
          title:
              single?.name ??
              l10n.clientHomeChildrenWithoutRoute(joinNames(l10n, names)),
          subtitle: single != null
              ? noRouteReasonForSingleChild(l10n, single)
              : children
                    .map((child) => noRouteReasonSentence(l10n, child))
                    .join(' · '),
          onTap: () =>
              openUnavailableFeature(context, l10n.clientHomeShortcutProposals),
        ),
      ],
    );
  }
}
