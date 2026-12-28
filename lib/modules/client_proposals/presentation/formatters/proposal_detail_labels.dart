import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_comparison.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

// One line of what a new version changed.
class VersionChange extends Equatable {
  const VersionChange({
    required this.label,
    required this.value,
    this.before,
    this.isSaving = false,
  });

  final String label;

  final String value;

  final String? before;

  final bool isSaving;

  @override
  List<Object?> get props => [label, value, before, isSaving];
}

List<VersionChange> versionChanges(
  AppLocalizations l10n,
  Proposal previous,
  Proposal current,
) {
  return [
    for (final field in compareProposalVersions(previous, current))
      ...switch (field) {
        ProposalComparisonField.amount => priceChanges(l10n, previous, current),
        ProposalComparisonField.schedule => scheduleTimeChanges(
          l10n,
          previous,
          current,
        ),
        ProposalComparisonField.installments => [
          changedValue(
            l10n,
            l10n.proposalComparisonInstallments,
            previous: previous,
            current: current,
            valueOf: (proposal) =>
                l10n.proposalComparisonInstallmentsValue(proposal.installments),
          ),
        ],
        ProposalComparisonField.period => [
          changedValue(
            l10n,
            l10n.proposalConditionPeriod,
            previous: previous,
            current: current,
            valueOf: (proposal) => formatProposalPeriod(l10n, proposal),
          ),
        ],
        ProposalComparisonField.dueDay => [
          changedValue(
            l10n,
            l10n.proposalDetailDueDay,
            previous: previous,
            current: current,
            valueOf: (proposal) =>
                l10n.proposalConditionDueDay(proposal.dueDay),
          ),
        ],
        ProposalComparisonField.enrollmentFee => [
          changedValue(
            l10n,
            l10n.proposalDetailEnrollmentFee,
            previous: previous,
            current: current,
            valueOf: (proposal) => switch (proposal.enrollmentFeeCents) {
              final fee? => formatMoney(l10n, fee),
              null => l10n.proposalComparisonNoFee,
            },
          ),
        ],
        ProposalComparisonField.adjustmentPolicy => [
          changedValue(
            l10n,
            l10n.proposalDetailAdjustment,
            previous: previous,
            current: current,
            valueOf: (proposal) =>
                adjustmentPolicyLabel(l10n, proposal.adjustmentPolicy),
          ),
        ],
        ProposalComparisonField.cancellationPolicy => [
          changedValue(
            l10n,
            l10n.proposalDetailCancellation,
            previous: previous,
            current: current,
            valueOf: (proposal) =>
                cancellationPolicyLabel(l10n, proposal.cancellationPolicy),
          ),
        ],
        ProposalComparisonField.daysAndLegs => [
          changedValue(
            l10n,
            l10n.proposalDetailDaysTitle,
            previous: previous,
            current: current,
            valueOf: (proposal) => formatProposalDaysAndLegs(l10n, proposal),
          ),
        ],
      },
  ];
}

VersionChange changedValue(
  AppLocalizations l10n,
  String label, {
  required Proposal previous,
  required Proposal current,
  required String Function(Proposal proposal) valueOf,
}) {
  return VersionChange(
    label: label,
    value: valueOf(current),
    before: l10n.versionChangeBefore(valueOf(previous)),
  );
}

List<VersionChange> priceChanges(
  AppLocalizations l10n,
  Proposal previous,
  Proposal current,
) {
  final monthly =
      current.installmentAmountCents - previous.installmentAmountCents;
  final total = current.totalAmountCents - previous.totalAmountCents;
  return [
    for (final (label, difference) in [
      (l10n.versionChangePerMonth, monthly),
      (l10n.versionChangeWholeContract, total),
    ])
      if (difference != 0)
        VersionChange(
          label: label,
          value: difference < 0
              ? l10n.proposalChangeLess(formatMoney(l10n, -difference))
              : l10n.proposalChangeMore(formatMoney(l10n, difference)),
          isSaving: difference < 0,
        ),
  ];
}

List<VersionChange> scheduleTimeChanges(
  AppLocalizations l10n,
  Proposal previous,
  Proposal current,
) {
  final students = current.items.length;
  return [
    for (final change in findScheduleChanges(previous, current))
      VersionChange(
        label: formatScheduleChangeTitle(
          l10n,
          change,
          namesChild:
              students > 1 && change.dependentFirstNames.length < students,
        ),
        value: formatShortClockTime(change.after),
        before: l10n.versionChangeBefore(formatShortClockTime(change.before)),
      ),
  ];
}

// "Período, vencimento e reajuste continuam iguais."
String? unchangedConditions(
  AppLocalizations l10n,
  Proposal previous,
  Proposal current,
) {
  final hasFee =
      previous.enrollmentFeeCents != null || current.enrollmentFeeCents != null;
  final names = [
    for (final (field, name) in [
      (ProposalComparisonField.period, l10n.unchangedPeriod),
      (ProposalComparisonField.dueDay, l10n.unchangedDueDay),
      if (hasFee) (ProposalComparisonField.enrollmentFee, l10n.unchangedFee),
      (ProposalComparisonField.adjustmentPolicy, l10n.unchangedAdjustment),
      (ProposalComparisonField.cancellationPolicy, l10n.unchangedCancellation),
    ])
      if (!hasFieldChanged(field, previous, current)) name,
  ];
  if (names.isEmpty) return null;
  return toBeginningOfSentenceCase(
    l10n.unchangedConditions(names.length, joinNames(l10n, names)),
    l10n.localeName,
  );
}

String formatProposalDaysAndLegs(AppLocalizations l10n, Proposal proposal) {
  return {
    for (final item in proposal.items) formatSlotsDaysAndLegs(l10n, item.slots),
  }.join(' / ');
}

String formatScheduleChangeTitle(
  AppLocalizations l10n,
  ScheduleChange change, {
  required bool namesChild,
}) {
  return [
    if (namesChild) joinNames(l10n, change.dependentFirstNames),
    routeLegLabel(l10n, change.leg),
    formatWeekdayList(l10n, change.weekdays),
  ].join(' · ');
}

// A closed request takes a new one; an open one waits for the same driver.
String proposalExpiredText(
  AppLocalizations l10n,
  ClientServiceRequest request,
  Proposal proposal,
) {
  final validUntil = formatDayAndMonth(l10n, proposal.validUntil);
  return switch (request.status) {
    ServiceRequestStatus.open => l10n.proposalExpiredReopened(
      validUntil,
      formatDayAndMonth(l10n, request.expiresAt),
    ),
    ServiceRequestStatus.answered => l10n.proposalExpiredDriverCanSend(
      validUntil,
    ),
    _ => l10n.proposalExpiredMessage(validUntil),
  };
}

// The reason the driver chose, told to the family.
String driverDeclineReasonForFamily(
  AppLocalizations l10n,
  RequestDeclineReason reason,
) {
  return switch (reason) {
    RequestDeclineReason.noSeats => l10n.driverDeclinedNoSeats,
    RequestDeclineReason.outOfRoute => l10n.driverDeclinedOutOfRoute,
    RequestDeclineReason.scheduleMismatch =>
      l10n.driverDeclinedScheduleMismatch,
    RequestDeclineReason.cannotMeetPrice => l10n.driverDeclinedPrice,
    RequestDeclineReason.other => l10n.driverDeclinedOther,
  };
}

IconData driverDeclineIcon(RequestDeclineReason reason) {
  return switch (reason) {
    RequestDeclineReason.noSeats => Icons.event_seat_outlined,
    RequestDeclineReason.outOfRoute => Icons.wrong_location_outlined,
    RequestDeclineReason.scheduleMismatch => Icons.schedule,
    RequestDeclineReason.cannotMeetPrice => Icons.payments_outlined,
    RequestDeclineReason.other => Icons.info_outline,
  };
}

// The full van only when that is the reason.
VanepIllustrationAsset driverDeclineIllustration(RequestDeclineReason? reason) {
  return reason == RequestDeclineReason.noSeats
      ? VanepIllustrationAsset.vanFull
      : VanepIllustrationAsset.contractCancelled;
}

String formatDaysLeft(
  AppLocalizations l10n,
  DateTime validUntil,
  DateTime now,
) {
  final daysLeft = calendarDaysBetween(now, validUntil.toLocal());
  return l10n.detailDaysLeft(daysLeft < 0 ? 0 : daysLeft);
}

// "17/10, às 14:00".
String formatDateAndTime(AppLocalizations l10n, DateTime instant) {
  return l10n.detailDateAndTime(
    formatDayAndMonth(l10n, instant),
    DateFormat.Hm(l10n.localeName).format(instant.toLocal()),
  );
}

// "sábado, 17/10, às 14:00".
String formatWeekdayDateAndTime(AppLocalizations l10n, DateTime instant) {
  final weekday = DateFormat.EEEE(l10n.localeName).format(instant.toLocal());
  return '$weekday, ${formatDateAndTime(l10n, instant)}';
}
