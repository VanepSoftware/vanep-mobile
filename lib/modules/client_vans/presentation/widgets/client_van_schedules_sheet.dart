import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/leg_times.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

Future<void> showClientVanSchedules(
  BuildContext context,
  List<ContractItem> passengers,
) {
  return showVanepSheet<void>(
    context: context,
    builder: (_) => ClientVanSchedulesSheet(passengers: passengers),
  );
}

class ClientVanSchedulesSheet extends StatelessWidget {
  const ClientVanSchedulesSheet({required this.passengers, super.key});

  final List<ContractItem> passengers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 8),
            VanepSheetHeader(title: l10n.clientVansSchedulesTitle),
            const SizedBox(height: 8),
            ...withSpacing([
              for (final passenger in passengers)
                PassengerSchedule(passenger: passenger),
            ], 12),
          ],
        ),
      ),
    );
  }
}

class PassengerSchedule extends StatelessWidget {
  const PassengerSchedule({required this.passenger, super.key});

  final ContractItem passenger;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepOutlinedPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            firstNameOf(passenger.dependentName),
            style: context.typography.cardTitle,
          ),
          const SizedBox(height: 2),
          Text(passenger.schoolName, style: context.typography.cardSubtitle),
          const SizedBox(height: 12),
          for (final leg in RouteLeg.values)
            for (final time in legScheduleOf(l10n, passenger.slots, leg))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: LegScheduleRow(leg: leg, schedule: time),
              ),
        ],
      ),
    );
  }
}

typedef LegSchedule = ({String time, String days});

// One line per time, with the days it happens on.
List<LegSchedule> legScheduleOf(
  AppLocalizations l10n,
  List<ScheduleSlot> slots,
  RouteLeg leg,
) {
  final byDay = timesOfLeg(slots, leg).byDay;
  final times = byDay.values.toSet().toList()..sort();
  return [
    for (final time in times)
      (
        time: formatShortClockTime(time),
        days: formatWeekdayList(l10n, <Weekday>[
          for (final MapEntry(key: weekday, value: dayTime) in byDay.entries)
            if (dayTime == time) weekday,
        ]),
      ),
  ];
}

class LegScheduleRow extends StatelessWidget {
  const LegScheduleRow({required this.leg, required this.schedule, super.key});

  final RouteLeg leg;
  final LegSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Icon(
          switch (leg) {
            RouteLeg.outbound => Icons.school_outlined,
            RouteLeg.homebound => Icons.home_outlined,
          },
          size: 20,
          color: context.palette.action,
        ),
        const SizedBox(width: 8),
        Text(routeLegLabel(l10n, leg), style: context.typography.body),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            schedule.days,
            textAlign: TextAlign.right,
            style: context.typography.cardSubtitle,
          ),
        ),
        const SizedBox(width: 12),
        Text(schedule.time, style: context.typography.cardTitle),
      ],
    );
  }
}
