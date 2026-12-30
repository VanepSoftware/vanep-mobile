import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/notifications/domain/value_objects/notification_day_group.dart';
import 'package:vanep_mobile/modules/notifications/domain/value_objects/notification_subject.dart';

String notificationDayGroupLabel(
  AppLocalizations l10n,
  NotificationDayGroup group,
) {
  return switch (group) {
    NotificationDayGroup.today => l10n.negotiationChatToday,
    NotificationDayGroup.yesterday => l10n.negotiationChatYesterday,
    NotificationDayGroup.thisWeek => l10n.notificationsGroupThisWeek,
    NotificationDayGroup.older => l10n.notificationsGroupOlder,
  };
}

String formatNotificationTime(
  AppLocalizations l10n,
  DateTime createdAt, {
  required DateTime now,
}) {
  final local = createdAt.toLocal();
  return switch (notificationDayGroupOf(local, now: now)) {
    NotificationDayGroup.today || NotificationDayGroup.yesterday => DateFormat(
      'H:mm',
      l10n.localeName,
    ).format(local),
    NotificationDayGroup.thisWeek => DateFormat.E(
      l10n.localeName,
    ).format(local),
    NotificationDayGroup.older when local.year == now.year => formatDayAndMonth(
      l10n,
      local,
    ),
    NotificationDayGroup.older => DateFormat(
      'dd/MM/yy',
      l10n.localeName,
    ).format(local),
  };
}

IconData notificationSubjectIcon(NotificationSubject subject) {
  return switch (subject) {
    NotificationSubject.chat => Icons.chat_bubble_outline,
    NotificationSubject.transport => Icons.airport_shuttle_outlined,
    NotificationSubject.contract => Icons.description_outlined,
    NotificationSubject.negotiation => Icons.request_quote_outlined,
    NotificationSubject.account => Icons.verified_user_outlined,
    NotificationSubject.other => Icons.notifications_outlined,
  };
}
