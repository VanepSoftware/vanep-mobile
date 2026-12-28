import 'package:intl/intl.dart';

import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

String withoutAbbreviationDot(String text) => text.replaceAll('.', '');

String formatDayAndMonth(AppLocalizations l10n, DateTime date) {
  return DateFormat('dd/MM', l10n.localeName).format(date.toLocal());
}

String formatDayMonthAndTime(AppLocalizations l10n, DateTime date) {
  return DateFormat('dd/MM HH:mm', l10n.localeName).format(date.toLocal());
}

// "17 dez 2027" and "1º fev 2027" / "17 Dec 2027" and "1 Feb 2027".
String formatCalendarDate(AppLocalizations l10n, DateTime date) =>
    '${formatCalendarDayAndMonth(l10n, date)} ${date.year}';

String formatCalendarDayAndMonth(AppLocalizations l10n, DateTime date) =>
    '${dayOfMonthLabel(l10n, date)} ${formatShortMonth(l10n, date)}';

// "1º de fevereiro de 2027" / "February 1, 2027".
String formatLongCalendarDate(AppLocalizations l10n, DateTime date) {
  return l10n.calendarLongDate(
    dayOfMonthLabel(l10n, date),
    DateFormat.MMMM(l10n.localeName).format(date),
    '${date.year}',
  );
}

// "Segunda, 1º de fevereiro" / "Monday, February 1".
String formatWeekdayDayAndMonth(AppLocalizations l10n, DateTime date) {
  return l10n.calendarWeekdayDayAndMonth(
    weekdayLabel(l10n, Weekday.values[date.weekday - 1]),
    dayOfMonthLabel(l10n, date),
    DateFormat.MMMM(l10n.localeName).format(date),
  );
}

// "1º de fevereiro" / "February 1".
String formatDayOfMonth(AppLocalizations l10n, DateTime date) {
  return l10n.calendarDayAndMonth(
    dayOfMonthLabel(l10n, date),
    DateFormat.MMMM(l10n.localeName).format(date),
  );
}

// "1º fev" / "Feb 1".
String formatDayAndShortMonth(AppLocalizations l10n, DateTime date) {
  return l10n.calendarDayAndShortMonth(
    dayOfMonthLabel(l10n, date),
    formatShortMonth(l10n, date),
  );
}

// "fev" / "Feb".
String formatShortMonth(AppLocalizations l10n, DateTime date) {
  return withoutAbbreviationDot(DateFormat.MMM(l10n.localeName).format(date));
}

String dayOfMonthLabel(AppLocalizations l10n, DateTime date) {
  return date.day == 1 ? l10n.calendarFirstDayOfMonth : '${date.day}';
}

String formatNumericDate(AppLocalizations l10n, DateTime date) {
  return DateFormat('dd/MM/yyyy', l10n.localeName).format(date);
}

String formatCalendarRange(
  AppLocalizations l10n,
  DateTime start,
  DateTime end,
) {
  final startLabel = start.year == end.year
      ? formatCalendarDayAndMonth(l10n, start)
      : formatCalendarDate(l10n, start);
  return l10n.calendarDateRange(startLabel, formatCalendarDate(l10n, end));
}
