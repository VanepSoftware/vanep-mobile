import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/adjustment_change_labels.dart';
import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/domain/iso_calendar_date.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/legs_summary.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_schools.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

String formatRequestChild(
  AppLocalizations l10n,
  RequestItem item,
  DateTime today,
) {
  final (name, age) = switch (item) {
    ClientRequestItem() => (
      item.dependentName,
      findAgeInYears(item.dependentBirthDate, today: today),
    ),
    DriverRequestItem() => (item.dependentFirstName, item.dependentAge),
    _ => ('', null),
  };
  if (age == null) return name;
  return l10n.negotiationChatChildWithAge(name, l10n.dependentsAgeYears(age));
}

String? formatRequestSchool(AppLocalizations l10n, RequestItem item) {
  final group = groupItemsBySchool([item]).single;
  final school = group.schoolName;
  if (school == null) return null;
  final shift = formatSchoolShift(l10n, group);
  return shift == null
      ? school
      : l10n.clientProposalsSchoolAndShift(school, shift);
}

List<String> formatRequestDays(AppLocalizations l10n, List<RequestedDay> days) {
  final weekdaysBySummary = <LegsSummary, List<Weekday>>{};
  for (final day in days) {
    final summary = summarizeLegsOfDay(
      needsOutbound: day.needsOutbound,
      needsReturn: day.needsReturn,
    );
    if (summary != null) {
      weekdaysBySummary.putIfAbsent(summary, () => []).add(day.weekday);
    }
  }
  return [
    for (final summary in LegsSummary.values)
      if (weekdaysBySummary[summary] case final weekdays?)
        '${formatWeekdayList(l10n, [for (final weekday in Weekday.values)
          if (weekdays.contains(weekday)) weekday])} · ${legsSummaryLabel(l10n, summary)}',
  ];
}

String formatOpenProposalBanner(AppLocalizations l10n, Proposal proposal) {
  return l10n.negotiationChatBanner(
    proposal.version,
    formatInstallments(
      l10n,
      proposal.installments,
      proposal.installmentAmountCents,
    ),
    formatDayAndMonth(l10n, proposal.validUntil),
  );
}

String formatChatDay(AppLocalizations l10n, DateTime day, DateTime today) {
  return switch (calendarDaysBetween(day, today)) {
    0 => l10n.negotiationChatToday,
    1 => l10n.negotiationChatYesterday,
    _ => formatCalendarDate(l10n, day),
  };
}

// What the adjustment asked to change, one line for each difference. Without
// the version it is about, only what was asked.
List<String> formatAskedAdjustment(
  AppLocalizations l10n,
  AdjustmentRequestedEvent event,
  Proposal? proposal,
) {
  final field = adjustmentFieldLabel(l10n, event.field);
  final suggestion = event.suggestion;
  if (suggestion == null) return [field];
  if (proposal == null) {
    final asked = formatAdjustmentSuggestion(l10n, suggestion);
    return [
      if (asked == null)
        field
      else
        l10n.negotiationChatSuggestion(field, asked),
    ];
  }
  final change = describeAdjustmentChange(proposal, suggestion);
  return change.isEmpty
      ? [field]
      : formatAdjustmentChange(
          l10n,
          change,
          hasManyStudents: proposal.items.length > 1,
        );
}

List<String> formatAdjustmentChange(
  AppLocalizations l10n,
  AdjustmentChange change, {
  required bool hasManyStudents,
}) {
  String fromTo(String label, String before, String after) {
    return l10n.negotiationChatSuggestion(
      label,
      l10n.driverProposalsFromTo(before, after),
    );
  }

  return switch (change) {
    PriceAdjustmentChange(:final beforeCents, :final afterCents) => [
      fromTo(
        l10n.negotiationAdjustmentFieldPrice,
        formatMoney(l10n, beforeCents),
        formatMoney(l10n, afterCents),
      ),
    ],
    InstallmentsAdjustmentChange(:final before, :final after) => [
      fromTo(
        l10n.negotiationAdjustmentFieldInstallments,
        l10n.installmentsCount(before),
        l10n.installmentsCount(after),
      ),
    ],
    final PeriodAdjustmentChange change => [
      if (change.hasNewStart)
        fromTo(
          l10n.driverAdjustmentStart,
          formatDayAndShortMonth(l10n, change.startsOnBefore),
          formatDayAndShortMonth(l10n, change.startsOnAfter),
        ),
      if (change.hasNewEnd)
        fromTo(
          l10n.driverAdjustmentEnd,
          formatDayAndShortMonth(l10n, change.endsOnBefore),
          formatDayAndShortMonth(l10n, change.endsOnAfter),
        ),
    ],
    ScheduleAdjustmentChange(:final students) => [
      for (final student in students) ...[
        if (hasManyStudents)
          l10n.driverAdjustmentScheduleOf(student.dependentFirstName)
        else
          l10n.driverAdjustmentSchedule,
        for (final day in student.days)
          if (formatWeekdayChange(l10n, day) case final sides)
            fromTo(
              weekdayLabel(l10n, day.weekday),
              formatDaySide(sides.before),
              formatDaySide(sides.after),
            ),
      ],
    ],
  };
}

// "Ida e volta" and "Ida 12:10, volta 17:00" in the middle of a sentence.
String formatDaySide(String side) => side.replaceAll('\n', ', ').toLowerCase();
