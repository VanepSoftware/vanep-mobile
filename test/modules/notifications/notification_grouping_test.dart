import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/notifications/domain/value_objects/notification_day_group.dart';
import 'package:vanep_mobile/modules/notifications/domain/value_objects/notification_subject.dart';
import 'package:vanep_mobile/modules/notifications/presentation/formatters/notification_labels.dart';

import 'notifications_fixtures.dart';

void main() {
  setUpAll(initializeDateFormatting);

  group('notificationSubjectOf', () {
    for (final (type, subject) in const [
      ('CHAT_MESSAGE', NotificationSubject.chat),
      ('CONTRACT_STARTED', NotificationSubject.transport),
      ('CONTRACT_SIGNED', NotificationSubject.contract),
      ('contract_cancelled', NotificationSubject.contract),
      ('PROPOSAL_RECEIVED', NotificationSubject.negotiation),
      ('SERVICE_REQUEST_EXPIRING', NotificationSubject.negotiation),
      ('DRIVER_APPROVED', NotificationSubject.account),
      ('SOMETHING_NEW', NotificationSubject.other),
      ('', NotificationSubject.other),
    ]) {
      test('"$type" is ${subject.name}', () {
        expect(notificationSubjectOf(type), subject);
      });
    }
  });

  group('notificationDayGroupOf', () {
    for (final (createdAt, day) in [
      (DateTime(2026, 12, 29, 0, 1), NotificationDayGroup.today),
      (DateTime(2026, 12, 30, 8), NotificationDayGroup.today),
      (DateTime(2026, 12, 28, 23, 59), NotificationDayGroup.yesterday),
      (DateTime(2026, 12, 27), NotificationDayGroup.thisWeek),
      (DateTime(2026, 12, 23), NotificationDayGroup.thisWeek),
      (DateTime(2026, 12, 22, 23, 59), NotificationDayGroup.older),
    ]) {
      test('$createdAt is ${day.name}', () {
        expect(notificationDayGroupOf(createdAt, now: notificationsNow), day);
      });
    }

    test('a notification from 23:50 read at 00:10 is from yesterday', () {
      expect(
        notificationDayGroupOf(
          DateTime(2026, 12, 28, 23, 50),
          now: DateTime(2026, 12, 29, 0, 10),
        ),
        NotificationDayGroup.yesterday,
      );
    });

    test('uses the local day of a UTC instant', () {
      expect(
        notificationDayGroupOf(
          DateTime(2026, 12, 28, 23, 50).toUtc(),
          now: DateTime(2026, 12, 29, 0, 10),
        ),
        NotificationDayGroup.yesterday,
      );
    });
  });

  test('groups keep the order of the list and leave empty days out', () {
    final first = testNotification(token: 'n1');
    final second = testNotification(token: 'n2');
    final old = testNotification(token: 'n3', createdAt: DateTime(2026, 12, 1));

    final groups = groupNotificationsByDay([
      first,
      second,
      old,
    ], now: notificationsNow);

    expect(groups.keys, [
      NotificationDayGroup.today,
      NotificationDayGroup.older,
    ]);
    expect(groups[NotificationDayGroup.today], [first, second]);
    expect(groups[NotificationDayGroup.older], [old]);
  });

  group('formatNotificationTime', () {
    for (final (createdAt, label) in [
      (DateTime(2026, 12, 29, 9, 12), '9:12'),
      (DateTime(2026, 12, 28, 17, 5), '17:05'),
      (DateTime(2026, 12, 25, 10), 'sex.'),
      (DateTime(2026, 12, 10), '10/12'),
      (DateTime(2025, 12, 27), '27/12/25'),
    ]) {
      test('shows $label', () {
        final l10n = lookupAppLocalizations(const Locale('pt'));

        expect(
          formatNotificationTime(l10n, createdAt, now: notificationsNow),
          label,
        );
      });
    }
  });
}
