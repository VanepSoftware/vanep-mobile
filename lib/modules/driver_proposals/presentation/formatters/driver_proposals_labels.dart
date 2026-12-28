import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/credential_hold.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_summary.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_schools.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';

String formatRequestChildrenFirstNames(
  AppLocalizations l10n,
  DriverServiceRequest request,
) {
  return joinNames(l10n, [
    for (final item in request.items) item.dependentFirstName,
  ]);
}

List<String> findRequestSchools(DriverServiceRequest request) {
  return [
    for (final group in groupItemsBySchool(request.items)) ?group.schoolName,
  ];
}

List<String> findPickupNeighborhoods(DriverServiceRequest request) {
  return [
    ...{for (final item in request.items) ?item.pickupNeighborhood},
  ];
}

// "20:14", in the time zone of the phone.
String formatTimeOfDay(AppLocalizations l10n, DateTime instant) {
  return DateFormat.Hm(l10n.localeName).format(instant.toLocal());
}

DateTime driverDeadlineOf(DriverServiceRequest request) {
  return request.currentProposal?.validUntil ?? request.expiresAt;
}

// "hoje", "amanhã" or "4 dias".
String formatDaysLeft(AppLocalizations l10n, DateTime deadline, DateTime now) {
  final daysLeft = calendarDaysBetween(now, deadline.toLocal());
  return l10n.driverProposalsDaysLeft(daysLeft < 0 ? 0 : daysLeft);
}

// An adjustment has no deadline on its card: what was asked says enough.
String? formatPendingDeadline(
  AppLocalizations l10n,
  DriverServiceRequest request,
  DateTime now,
) {
  if (driverTurnOf(request) == DriverTurn.adjustmentRequested) return null;
  return formatProposalExpiry(l10n, driverDeadlineOf(request), now);
}

String formatPendingSubject(
  AppLocalizations l10n,
  DriverServiceRequest request,
) {
  return switch (driverTurnOf(request)) {
    DriverTurn.newRequest => l10n.driverProposalsNewRequest,
    DriverTurn.adjustmentRequested => l10n.driverProposalsAdjustmentRequested,
    _ => switch (credentialHoldOf(request.currentProposal)) {
      final hold? => credentialHoldLabel(l10n, hold),
      null => l10n.proposalDetailTitle,
    },
  };
}

List<String> formatPendingAdjustments(
  AppLocalizations l10n,
  ProposalSummary proposal,
) {
  final suggestions = latestSuggestionsOf(proposal.pendingAdjustments);
  if (suggestions.isEmpty) return [l10n.driverProposalsAdjustmentSeeMessage];
  return [
    for (final suggestion in suggestions)
      l10n.driverProposalsAdjustmentAsked(
        formatSuggestedChange(l10n, proposal, suggestion),
      ),
  ];
}

String formatSuggestedChange(
  AppLocalizations l10n,
  ProposalSummary proposal,
  ProposalAdjustmentSuggestion suggestion,
) {
  return switch (describeAdjustmentChangeOfSummary(proposal, suggestion)) {
    PriceAdjustmentChange(:final beforeCents, :final afterCents) =>
      l10n.driverProposalsFromTo(
        formatMoney(l10n, beforeCents),
        formatMoney(l10n, afterCents),
      ),
    InstallmentsAdjustmentChange(:final before, :final after) =>
      l10n.driverProposalsFromTo(
        l10n.installmentsCount(before),
        l10n.installmentsCount(after),
      ),
    _ => adjustmentSubject(l10n, suggestion),
  };
}

String credentialHoldLabel(AppLocalizations l10n, CredentialHold hold) {
  final label = hold.dependsOnDriver
      ? l10n.driverProposalsCredentialResend(
          documentTypeLabel(l10n, hold.first),
        )
      : documentSituationLabel(l10n, hold.first, DocumentSituation.inReview);
  if (hold.othersCount == 0) return label;
  return l10n.driverProposalsCredentialMore(label, hold.othersCount);
}

String formatVacancies(AppLocalizations l10n, ShiftSeats seats) {
  return seats.vacancies == 0
      ? l10n.vanCentralShiftFull
      : l10n.vanCentralShiftVacancies(seats.vacancies);
}

String formatShiftVacancies(AppLocalizations l10n, ShiftSeats seats) {
  return l10n.driverSeatsShiftVacancies(
    operationShiftLabel(l10n, seats.shift),
    formatVacancies(l10n, seats),
  );
}

IconData proposalDeclineReasonIcon(ProposalDeclineReason reason) {
  return switch (reason) {
    ProposalDeclineReason.priceTooHigh => Icons.payments_outlined,
    ProposalDeclineReason.scheduleMismatch => Icons.schedule,
    ProposalDeclineReason.choseAnotherDriver => Icons.handshake_outlined,
    ProposalDeclineReason.noLongerNeeded => Icons.event_busy_outlined,
    ProposalDeclineReason.other => Icons.chat_bubble_outline,
  };
}

String formatAnswerDeadline(AppLocalizations l10n, DateTime deadline) {
  return l10n.driverRequestAnswerBy(
    formatDayAndMonth(l10n, deadline),
    formatTimeOfDay(l10n, deadline),
  );
}
