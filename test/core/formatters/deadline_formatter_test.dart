import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

void main() {
  late AppLocalizations pt;
  late AppLocalizations en;

  setUpAll(() async {
    await initializeDateFormatting('pt');
    await initializeDateFormatting('en');
    pt = await AppLocalizations.delegate.load(const Locale('pt'));
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('formatDayAndTime', () {
    test('shows the day and the time of the device', () {
      final deadline = DateTime(2026, 12, 5, 15, 10);

      expect(formatDayAndTime(pt, deadline), '05/12 às 15:10');
      expect(formatDayAndTime(en, deadline), '05/12 at 15:10');
    });

    test('an instant of the back is shown in the time zone of the device', () {
      final instant = DateTime.utc(2026, 12, 5, 18, 10);
      final local = instant.toLocal();
      final day = local.day.toString().padLeft(2, '0');
      final month = local.month.toString().padLeft(2, '0');
      final hour = local.hour.toString().padLeft(2, '0');
      final minute = local.minute.toString().padLeft(2, '0');

      expect(formatDayAndTime(pt, instant), '$day/$month às $hour:$minute');
    });

    test(
      'an instant of the back is not shown in UTC on a device elsewhere',
      () {
        final instant = DateTime.utc(2026, 12, 5, 18, 10);

        expect(formatDayAndTime(pt, instant), isNot('05/12 às 18:10'));
      },
      skip: DateTime(2026, 12, 5).timeZoneOffset == Duration.zero
          ? 'the machine is on UTC'
          : false,
    );
  });

  group('wholeHoursLeft', () {
    final now = DateTime.utc(2026, 12, 3, 15, 10);

    test('counts the whole hours, rounded down', () {
      expect(wholeHoursLeft(now, now.add(const Duration(hours: 47))), 47);
      expect(
        wholeHoursLeft(now, now.add(const Duration(hours: 47, minutes: 59))),
        47,
      );
    });

    test('under one hour is zero', () {
      expect(wholeHoursLeft(now, now.add(const Duration(minutes: 59))), 0);
    });

    test('at or after the deadline there is nothing left', () {
      expect(wholeHoursLeft(now, now), isNull);
      expect(
        wholeHoursLeft(now, now.subtract(const Duration(minutes: 1))),
        isNull,
      );
    });

    test('compares instants whatever their time zone', () {
      final localNow = now.toLocal();

      expect(wholeHoursLeft(localNow, now.add(const Duration(hours: 3))), 3);
    });
  });

  group('formatHoursLeft', () {
    final now = DateTime.utc(2026, 12, 3, 15, 10);

    test('shows the whole hours left', () {
      expect(
        formatHoursLeft(
          pt,
          now,
          now.add(const Duration(hours: 47, minutes: 30)),
        ),
        '47 h',
      );
    });

    test('under one hour shows "< 1 h"', () {
      expect(
        formatHoursLeft(pt, now, now.add(const Duration(minutes: 20))),
        '< 1 h',
      );
    });

    test('after the deadline shows nothing', () {
      expect(
        formatHoursLeft(pt, now, now.subtract(const Duration(hours: 1))),
        isNull,
      );
    });
  });

  test('under 12 hours left is urgent', () {
    final now = DateTime.utc(2026, 12, 3, 15, 10);

    expect(
      isDeadlineUrgent(now, now.add(const Duration(hours: 11, minutes: 59))),
      isTrue,
    );
    expect(isDeadlineUrgent(now, now.add(const Duration(hours: 12))), isFalse);
  });
}
