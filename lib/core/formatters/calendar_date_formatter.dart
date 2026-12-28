import 'package:intl/intl.dart';

import 'package:vanep_mobile/l10n/app_localizations.dart';

String withoutAbbreviationDot(String text) => text.replaceAll('.', '');

String formatDayAndMonth(AppLocalizations l10n, DateTime date) {
  return DateFormat('dd/MM', l10n.localeName).format(date.toLocal());
}

String formatDayMonthAndTime(AppLocalizations l10n, DateTime date) {
  return DateFormat('dd/MM HH:mm', l10n.localeName).format(date.toLocal());
}

// "1º fev 2027" / "Feb 1 2027".
String formatCalendarDate(AppLocalizations l10n, DateTime date) {
  return '${formatDayAndShortMonth(l10n, date)} ${date.year}';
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
      ? formatDayAndShortMonth(l10n, start)
      : formatCalendarDate(l10n, start);
  return l10n.calendarDateRange(startLabel, formatCalendarDate(l10n, end));
}

// "1º fev a 17 dez": the year appears only when it changes on the way.
String formatCalendarDayRange(
  AppLocalizations l10n,
  DateTime start,
  DateTime end,
) {
  if (start.year != end.year) return formatCalendarRange(l10n, start, end);
  return l10n.calendarDateRange(
    formatDayAndShortMonth(l10n, start),
    formatDayAndShortMonth(l10n, end),
  );
}
