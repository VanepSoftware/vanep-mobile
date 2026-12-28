import 'package:intl/intl.dart';

import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/legs_summary.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_schools.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';

export 'package:vanep_mobile/core/formatters/schedule_labels.dart';

String adjustmentPolicyLabel(
  AppLocalizations l10n,
  ProposalAdjustmentPolicy policy,
) {
  return switch (policy) {
    ProposalAdjustmentPolicy.none => l10n.negotiationAdjustmentPolicyNone,
    ProposalAdjustmentPolicy.ipcaAtRenewal =>
      l10n.negotiationAdjustmentPolicyIpcaAtRenewal,
  };
}

String cancellationPolicyLabel(
  AppLocalizations l10n,
  ProposalCancellationPolicy policy,
) {
  return switch (policy) {
    ProposalCancellationPolicy.notice30Days =>
      l10n.negotiationCancellationNotice30Days,
    ProposalCancellationPolicy.notice30DaysWithFee =>
      l10n.negotiationCancellationNotice30DaysWithFee,
  };
}

String adjustmentFieldLabel(
  AppLocalizations l10n,
  ProposalAdjustmentField field,
) {
  return switch (field) {
    ProposalAdjustmentField.price => l10n.negotiationAdjustmentFieldPrice,
    ProposalAdjustmentField.installments =>
      l10n.negotiationAdjustmentFieldInstallments,
    ProposalAdjustmentField.schedule => l10n.negotiationAdjustmentFieldSchedule,
    ProposalAdjustmentField.period => l10n.negotiationAdjustmentFieldPeriod,
    ProposalAdjustmentField.other => l10n.negotiationAdjustmentFieldOther,
  };
}

// A new week does not fit in one line, and "other" has only its message.
String? formatAdjustmentSuggestion(
  AppLocalizations l10n,
  ProposalAdjustmentSuggestion? suggestion,
) {
  return switch (suggestion) {
    PriceSuggestion(:final installmentAmountCents) => formatMoney(
      l10n,
      installmentAmountCents,
    ),
    InstallmentsSuggestion(:final installments) => l10n.installmentsCount(
      installments,
    ),
    PeriodSuggestion(:final startsOn, :final endsOn) => formatCalendarRange(
      l10n,
      startsOn,
      endsOn,
    ),
    ScheduleSuggestion() || null => null,
  };
}

String proposalDeclineReasonLabel(
  AppLocalizations l10n,
  ProposalDeclineReason reason,
) {
  return switch (reason) {
    ProposalDeclineReason.priceTooHigh =>
      l10n.proposalDeclineReasonPriceTooHigh,
    ProposalDeclineReason.scheduleMismatch =>
      l10n.proposalDeclineReasonScheduleMismatch,
    ProposalDeclineReason.choseAnotherDriver =>
      l10n.proposalDeclineReasonChoseAnotherDriver,
    ProposalDeclineReason.noLongerNeeded =>
      l10n.proposalDeclineReasonNoLongerNeeded,
    ProposalDeclineReason.other => l10n.negotiationDeclineReasonOther,
  };
}

// A negotiation already had a proposal, so "no seats" says there are no longer
// any.
String requestDeclineReasonLabel(
  AppLocalizations l10n,
  RequestDeclineReason reason, {
  required bool endsNegotiation,
}) {
  return switch (reason) {
    RequestDeclineReason.noSeats =>
      endsNegotiation
          ? l10n.requestDeclineReasonNoSeatsAnymore
          : l10n.requestDeclineReasonNoSeats,
    RequestDeclineReason.outOfRoute => l10n.requestDeclineReasonOutOfRoute,
    RequestDeclineReason.scheduleMismatch =>
      l10n.requestDeclineReasonScheduleMismatch,
    RequestDeclineReason.cannotMeetPrice =>
      l10n.requestDeclineReasonCannotMeetPrice,
    RequestDeclineReason.other => l10n.negotiationDeclineReasonOther,
  };
}

String clientTurnLabel(AppLocalizations l10n, ClientTurn turn) {
  return switch (turn) {
    ClientTurn.requestSent => l10n.negotiationClientTurnRequestSent,
    ClientTurn.proposalReceived => l10n.negotiationClientTurnProposalReceived,
    ClientTurn.adjustmentRequested =>
      l10n.negotiationClientTurnAdjustmentRequested,
    ClientTurn.awaitingSignature => l10n.negotiationClientTurnAwaitingSignature,
    ClientTurn.accepted => l10n.negotiationClientTurnAccepted,
    ClientTurn.contractCancelled => l10n.negotiationClientTurnContractCancelled,
    ClientTurn.declinedByDriver => l10n.negotiationClientTurnDeclinedByDriver,
    ClientTurn.closedByClient => l10n.negotiationClientTurnClosedByClient,
    ClientTurn.contractedElsewhere =>
      l10n.negotiationClientTurnContractedElsewhere,
    ClientTurn.expired => l10n.negotiationClientTurnExpired,
  };
}

String requestClosureTitle(AppLocalizations l10n, RequestClosure closure) {
  return switch (closure) {
    RequestClosure.contractedElsewhere => l10n.requestClosedTitle,
    RequestClosure.cancelledByFamily => l10n.requestCancelledTitle,
  };
}

// The reason in the detail header, by who reads it.
String requestClosureReason(
  AppLocalizations l10n,
  RequestClosure closure, {
  required bool isDriver,
}) {
  return switch (closure) {
    RequestClosure.contractedElsewhere =>
      isDriver
          ? l10n.requestClosedDriverReason
          : l10n.requestClosedClientReason,
    RequestClosure.cancelledByFamily => l10n.requestCancelledReason,
  };
}

String negotiationFailureMessage(
  AppLocalizations l10n,
  NegotiationFailure failure,
) {
  return switch (failure) {
    NegotiationNetworkFailure() => l10n.negotiationFailureNetwork,
    NegotiationNotFoundFailure() => l10n.negotiationFailureNotFound,
    NegotiationInvalidFailure() => l10n.negotiationFailureInvalid,
    NegotiationConflictFailure(:final detail) ||
    NegotiationRejectedFailure(
      :final detail,
    ) when detail.trim().isNotEmpty => detail,
    _ => l10n.negotiationFailureUnexpected,
  };
}

String proposalStatusLabel(AppLocalizations l10n, ProposalStatus status) {
  return switch (status) {
    ProposalStatus.sent => l10n.negotiationProposalStatusSent,
    ProposalStatus.accepted => l10n.negotiationProposalStatusAccepted,
    ProposalStatus.superseded => l10n.negotiationProposalStatusSuperseded,
    ProposalStatus.declined => l10n.negotiationProposalStatusDeclined,
    ProposalStatus.expired => l10n.negotiationProposalStatusExpired,
    ProposalStatus.withdrawn => l10n.negotiationProposalStatusWithdrawn,
  };
}

String formatProposalPeriod(AppLocalizations l10n, Proposal proposal) {
  return formatCalendarRange(l10n, proposal.startsOn, proposal.endsOn);
}

String formatProposalVehicle(AppLocalizations l10n, ProposalVehicle vehicle) {
  return l10n.negotiationVehicle(
    vehicle.model,
    vehicle.manufactureYear,
    vehicle.capacity,
  );
}

String negotiationEventTitle(
  AppLocalizations l10n,
  NegotiationEvent event, {
  required bool isDriver,
}) {
  return switch (event) {
    RequestSentEvent() =>
      isDriver
          ? l10n.negotiationHistoryRequestReceived
          : l10n.negotiationHistoryYouRequested,
    ProposalSentEvent(:final version, :final installmentAmountCents) =>
      l10n.negotiationHistoryVersion(
        version,
        formatMoney(l10n, installmentAmountCents),
      ),
    AdjustmentRequestedEvent(:final suggestion) =>
      isDriver
          ? l10n.negotiationHistoryFamilyAsked(
              adjustmentSubject(l10n, suggestion),
            )
          : l10n.negotiationHistoryYouAsked(
              adjustmentSubject(l10n, suggestion),
            ),
    ProposalAcceptedEvent() => l10n.negotiationHistoryAccepted,
    ProposalDeclinedEvent() =>
      isDriver
          ? l10n.negotiationHistoryDeclined
          : l10n.negotiationHistoryYouDeclined,
    ProposalKeptEvent(:final version) =>
      isDriver
          ? l10n.negotiationChatKeptByViewer(version)
          : l10n.negotiationHistoryKept(version),
    RequestDeclinedEvent() =>
      isDriver
          ? l10n.negotiationHistoryYouDeclinedRequest
          : l10n.negotiationHistoryRequestDeclined,
    NegotiationClosedEvent(closure: RequestClosure.cancelledByFamily) =>
      isDriver
          ? l10n.requestCancelledReason
          : l10n.negotiationHistoryYouCancelled,
    NegotiationClosedEvent(:final hadProposal) =>
      hadProposal
          ? l10n.negotiationHistoryProposalClosed
          : l10n.negotiationHistoryRequestClosed,
  };
}

// What was asked, inside a sentence: "Você pediu 10 parcelas".
String adjustmentSubject(
  AppLocalizations l10n,
  ProposalAdjustmentSuggestion? suggestion,
) {
  return switch (suggestion) {
    PriceSuggestion(:final installmentAmountCents) => formatMoney(
      l10n,
      installmentAmountCents,
    ),
    InstallmentsSuggestion(:final installments) =>
      l10n.proposalComparisonInstallmentsValue(installments),
    PeriodSuggestion() => l10n.negotiationSubjectPeriod,
    ScheduleSuggestion() => l10n.negotiationSubjectSchedule,
    null => l10n.negotiationSubjectOther,
  };
}

VanepTimelineState negotiationEventState(
  NegotiationEvent event, {
  required bool isLast,
  required bool isOpen,
}) {
  return switch (event) {
    ProposalDeclinedEvent() ||
    RequestDeclinedEvent() ||
    NegotiationClosedEvent() => VanepTimelineState.failed,
    _ when isLast && isOpen => VanepTimelineState.current,
    _ => VanepTimelineState.done,
  };
}

String? formatSchoolShift(AppLocalizations l10n, SchoolGroup group) {
  final shift = group.shift;
  if (shift != null) return formatShift(l10n, shift);
  return group.hasVaryingShift ? l10n.negotiationShiftVaries : null;
}

String formatProposalStartDate(AppLocalizations l10n, DateTime startsOn) {
  final day = startsOn.day == 1
      ? l10n.clientProposalsFirstDayOfMonth
      : '${startsOn.day}';
  final month = withoutAbbreviationDot(
    DateFormat.MMM(l10n.localeName).format(startsOn),
  );
  return l10n.clientProposalsStartingOn(
    l10n.clientProposalsDayMonth(day, month),
  );
}

String formatRequestedDaysAndStart(
  AppLocalizations l10n,
  ServiceRequest request,
  DateTime startsOn,
) {
  final weekdays = formatWeekdayList(l10n, requestedWeekdays(request.items));
  return '$weekdays · ${formatProposalStartDate(l10n, startsOn)}';
}

String formatProposalExpiry(
  AppLocalizations l10n,
  DateTime validUntil,
  DateTime now,
) {
  final daysLeft = calendarDaysBetween(now, validUntil.toLocal());
  return l10n.clientProposalsExpiresIn(daysLeft < 0 ? 0 : daysLeft);
}

String formatSlotsDaysAndLegs(AppLocalizations l10n, List<ScheduleSlot> slots) {
  final weekdays = [
    for (final weekday in Weekday.values)
      if (slots.any((slot) => slot.weekday == weekday)) weekday,
  ];
  final legs = summarizeSlots(slots);
  final days = formatWeekdayList(l10n, weekdays);
  return legs == null ? days : '$days · ${legsSummaryLabel(l10n, legs)}';
}
