import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';

enum NotificationDayGroup { today, yesterday, thisWeek, older }

NotificationDayGroup notificationDayGroupOf(
  DateTime createdAt, {
  required DateTime now,
}) {
  return switch (calendarDaysBetween(createdAt.toLocal(), now)) {
    // A date ahead of the device clock counts as today.
    <= 0 => NotificationDayGroup.today,
    1 => NotificationDayGroup.yesterday,
    <= 6 => NotificationDayGroup.thisWeek,
    _ => NotificationDayGroup.older,
  };
}

Map<NotificationDayGroup, List<AppNotification>> groupNotificationsByDay(
  List<AppNotification> items, {
  required DateTime now,
}) {
  final groups = <NotificationDayGroup, List<AppNotification>>{};
  for (final item in items) {
    final group = notificationDayGroupOf(item.createdAt, now: now);
    groups.putIfAbsent(group, () => []).add(item);
  }
  return groups;
}
