import 'package:intl/intl.dart';

import 'package:vanep_mobile/l10n/app_localizations.dart';

const deadlineUrgentHours = 12;

String formatDayAndTime(AppLocalizations l10n, DateTime instant) {
  final local = instant.toLocal();
  return l10n.deadlineDayAtTime(
    DateFormat('dd/MM', l10n.localeName).format(local),
    DateFormat('HH:mm', l10n.localeName).format(local),
  );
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
  final hours = wholeHoursLeft(now, deadline);
  return hours != null && hours < deadlineUrgentHours;
}
