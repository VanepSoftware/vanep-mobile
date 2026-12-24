import 'package:intl/intl.dart';

import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

const deadlineUrgentHours = 12;

String formatDayAndTime(AppLocalizations l10n, DateTime instant) {
  final local = instant.toLocal();
  return l10n.deadlineDayAtTime(
    DateFormat.Md(l10n.localeName).format(local),
    DateFormat.Hm(l10n.localeName).format(local),
  );
}

// "hoje às 15:10", "amanhã às 15:10" or, further away, "15/10 às 15:10".
String formatRelativeDeadline(
  AppLocalizations l10n,
  DateTime now,
  DateTime deadline,
) {
  final local = deadline.toLocal();
  final time = DateFormat.Hm(l10n.localeName).format(local);
  return switch (calendarDaysBetween(now, local)) {
    0 => l10n.deadlineTodayAtTime(time),
    1 => l10n.deadlineTomorrowAtTime(time),
    _ => formatDayAndTime(l10n, deadline),
  };
}

int? wholeHoursLeft(DateTime now, DateTime deadline) {
  final left = deadline.difference(now);
  return left > Duration.zero ? left.inHours : null;
}

String? formatHoursLeft(
  AppLocalizations l10n,
  DateTime now,
  DateTime deadline,
) {
  return switch (wholeHoursLeft(now, deadline)) {
    null => null,
    0 => l10n.deadlineUnderOneHour,
    final hours => l10n.deadlineHoursLeft(hours),
  };
}

bool isDeadlineUrgent(DateTime now, DateTime deadline) {
  return deadline.difference(now) < const Duration(hours: deadlineUrgentHours);
}
