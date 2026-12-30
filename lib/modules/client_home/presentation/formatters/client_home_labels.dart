import 'package:intl/intl.dart';

import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/client_home.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/needs_you_item.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/van_day.dart';

String formatWeekday(AppLocalizations l10n, DateTime date) {
  return switch (date.weekday) {
    DateTime.monday => l10n.clientHomeWeekdayMonday,
    DateTime.tuesday => l10n.clientHomeWeekdayTuesday,
    DateTime.wednesday => l10n.clientHomeWeekdayWednesday,
    DateTime.thursday => l10n.clientHomeWeekdayThursday,
    DateTime.friday => l10n.clientHomeWeekdayFriday,
    DateTime.saturday => l10n.clientHomeWeekdaySaturday,
    _ => l10n.clientHomeWeekdaySunday,
  };
}

String formatShortWeekday(AppLocalizations l10n, DateTime date) {
  return switch (date.weekday) {
    DateTime.monday => l10n.clientHomeWeekdayShortMonday,
    DateTime.tuesday => l10n.clientHomeWeekdayShortTuesday,
    DateTime.wednesday => l10n.clientHomeWeekdayShortWednesday,
    DateTime.thursday => l10n.clientHomeWeekdayShortThursday,
    DateTime.friday => l10n.clientHomeWeekdayShortFriday,
    DateTime.saturday => l10n.clientHomeWeekdayShortSaturday,
    _ => l10n.clientHomeWeekdayShortSunday,
  };
}

String formatDateLine(AppLocalizations l10n, DateTime date) {
  return l10n.clientHomeDateLine(
    formatWeekday(l10n, date),
    date.day,
    DateFormat.MMMM(l10n.localeName).format(date),
  );
}

String formatTimeOfDay(AppLocalizations l10n, DateTime moment) {
  return l10n.clientHomeTimeOfDay(
    '${moment.hour}',
    moment.minute.toString().padLeft(2, '0'),
  );
}

String formatClockTime(DateTime moment) => DateFormat.Hm().format(moment);

String formatTimeWindow(AppLocalizations l10n, DateTime start, DateTime end) {
  return '${formatTimeOfDay(l10n, start)}–${formatTimeOfDay(l10n, end)}';
}

/// Placeholder for a time the API does not know.
const missingTime = '—';

String formatOptionalTimeOfDay(AppLocalizations l10n, DateTime? moment) =>
    moment == null ? missingTime : formatTimeOfDay(l10n, moment);

String formatOptionalTimeWindow(
  AppLocalizations l10n,
  DateTime? start,
  DateTime? end,
) {
  if (start == null) return missingTime;
  if (end == null || end == start) return formatTimeOfDay(l10n, start);
  return formatTimeWindow(l10n, start, end);
}

String formatDayMonth(AppLocalizations l10n, DateTime date) =>
    DateFormat.Md(l10n.localeName).format(date);

// The client has 48 hours to sign, so the weekday alone tells the day.
String formatSignBy(AppLocalizations l10n, DateTime signBy, DateTime now) {
  final localSignBy = signBy.toLocal();
  final daysLeft = calendarDaysBetween(now, localSignBy);
  if (daysLeft == 0) return l10n.clientHomeUntilToday;
  return l10n.clientHomeUntilDate(
    daysLeft < DateTime.daysPerWeek
        ? formatWeekday(l10n, localSignBy).toLowerCase()
        : formatDayMonth(l10n, localSignBy),
  );
}

// "João Pedro Lima · 12x de R$ 300".
String formatContractToSign(AppLocalizations l10n, ContractToSignItem item) {
  return l10n.clientHomeDriverAndInstallments(
    item.driverName,
    l10n.contractInstallmentsOf(
      item.installments,
      formatMoney(l10n, item.installmentAmountCents),
    ),
  );
}

String formatMonthName(AppLocalizations l10n, DateTime date) {
  return DateFormat.MMMM(l10n.localeName).format(date);
}

String formatHeadline(
  AppLocalizations l10n,
  HomeHeadline headline,
  String firstName,
) {
  return switch (headline) {
    HomeHeadline.hello => l10n.homeGreeting(firstName),
    HomeHeadline.goodMorning => l10n.clientHomeGoodMorning(firstName),
    HomeHeadline.goodAfternoon => l10n.clientHomeGoodAfternoon(firstName),
    HomeHeadline.goodEvening => l10n.clientHomeGoodEvening(firstName),
    HomeHeadline.goodWeekend => l10n.clientHomeGoodWeekend,
    HomeHeadline.vanArriving => l10n.clientHomeVanArriving,
    HomeHeadline.allGood => l10n.clientHomeAllGood,
  };
}

String formatLeg(AppLocalizations l10n, TripLeg leg) {
  return switch (leg) {
    TripLeg.going => l10n.clientHomeLegGoing,
    TripLeg.returning => l10n.clientHomeLegReturning,
  };
}

String formatStage(AppLocalizations l10n, TripStage stage) {
  return switch (stage) {
    TripStage.boarding => l10n.clientHomeStageBoarding,
    TripStage.school => l10n.clientHomeStageSchool,
    TripStage.departure => l10n.clientHomeStageDeparture,
    TripStage.home => l10n.clientHomeStageHome,
  };
}

String formatMilestone(AppLocalizations l10n, DayMilestoneKind kind) {
  return switch (kind) {
    DayMilestoneKind.homeBoarding => l10n.clientHomeMilestoneHomeBoarding,
    DayMilestoneKind.schoolArrival => l10n.clientHomeMilestoneSchoolArrival,
    DayMilestoneKind.schoolDeparture => l10n.clientHomeMilestoneSchoolDeparture,
    DayMilestoneKind.homeArrival => l10n.clientHomeMilestoneHomeArrival,
  };
}

String formatStopChange(AppLocalizations l10n, StopChange change) {
  return switch (change.leg) {
    TripLeg.going => l10n.clientHomeStopChangeGoing(
      change.childName,
      change.placeLabel,
    ),
    TripLeg.returning => l10n.clientHomeStopChangeReturning(
      change.childName,
      change.placeLabel,
    ),
  };
}

String formatShortcut(AppLocalizations l10n, HomeShortcut shortcut) {
  return switch (shortcut) {
    HomeShortcut.reportAbsence => l10n.clientHomeShortcutReportAbsence,
    HomeShortcut.seeOnMap => l10n.clientHomeShortcutSeeOnMap,
    HomeShortcut.adjustStop => l10n.clientHomeShortcutAdjustStop,
    HomeShortcut.payments => l10n.clientHomeShortcutPayments,
    HomeShortcut.proposals => l10n.clientHomeShortcutProposals,
    HomeShortcut.contracts => l10n.clientHomeShortcutContracts,
  };
}
