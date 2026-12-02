import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/credential_hold.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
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

String formatClientAndChildren(
  AppLocalizations l10n,
  DriverServiceRequest request,
) {
  return l10n.driverProposalsClientAndChildren(
    request.clientFirstName,
    formatRequestChildrenFirstNames(l10n, request),
  );
}

List<String> formatRequestSchools(
  AppLocalizations l10n,
  DriverServiceRequest request,
) {
  return [
    for (final group in groupItemsBySchool(request.items))
      if (group.schoolName case final school?)
        switch (formatSchoolShift(l10n, group)) {
          final shift? => l10n.clientProposalsSchoolAndShift(school, shift),
          null => school,
        },
  ];
}

List<String> formatPickupNeighborhoods(
  AppLocalizations l10n,
  DriverServiceRequest request,
) {
  return [
    for (final neighborhood in {
      for (final item in request.items) ?item.pickupNeighborhood,
    })
      l10n.negotiationChatPickupIn(neighborhood),
  ];
}

String formatDriverTurnTitle(
  AppLocalizations l10n,
  DriverServiceRequest request,
) {
  final proposal = request.currentProposal;
  return switch (driverTurnOf(request)) {
    DriverTurn.newRequest => l10n.driverProposalsNewRequest,
    DriverTurn.adjustmentRequested => l10n.driverProposalsAdjustmentRequested,
    _ when proposal != null => formatInstallments(
      l10n,
      proposal.installments,
      proposal.installmentAmountCents,
    ),
    _ => '',
  };
}

String? formatDriverTurnDeadline(
  AppLocalizations l10n,
  DriverServiceRequest request,
  DateTime now,
) {
  final proposal = request.currentProposal;
  return switch (driverTurnOf(request)) {
    DriverTurn.newRequest => formatProposalExpiry(l10n, request.expiresAt, now),
    DriverTurn.waitingForFamily when proposal != null => formatProposalExpiry(
      l10n,
      proposal.validUntil,
      now,
    ),
    _ => null,
  };
}

String formatRequestReceived(
  AppLocalizations l10n,
  DriverServiceRequest request,
  DateTime now,
) {
  final daysAgo = calendarDaysBetween(request.createdAt.toLocal(), now);
  return l10n.driverRequestReceived(daysAgo < 0 ? 0 : daysAgo);
}

String formatDriverStudentDetail(
  AppLocalizations l10n,
  DriverRequestItem item,
) {
  return formatStudentDetail(l10n, item, ageInYears: item.dependentAge);
}

String? proposalDraftErrorLabel(
  AppLocalizations l10n,
  ProposalDraftError error,
) {
  return switch (error) {
    ProposalDraftError.totalBelowOneCentPerInstallment =>
      l10n.proposalComposerErrorBelowOneCent,
    ProposalDraftError.installmentsOutOfRange =>
      l10n.proposalComposerErrorRange(1, proposalMaxInstallments),
    ProposalDraftError.dueDayOutOfRange => l10n.proposalComposerErrorRange(
      1,
      proposalMaxDueDay,
    ),
    ProposalDraftError.validDaysOutOfRange => l10n.proposalComposerErrorRange(
      1,
      proposalMaxValidDays,
    ),
    ProposalDraftError.startDateInPast => l10n.proposalComposerErrorStartInPast,
    ProposalDraftError.endNotAfterStart =>
      l10n.proposalComposerErrorEndNotAfterStart,
    ProposalDraftError.periodTooLong => l10n.proposalComposerErrorPeriodTooLong(
      proposalMaxPeriodMonths,
    ),
    ProposalDraftError.studentWithoutLeg =>
      l10n.proposalComposerErrorStudentWithoutLeg,
    _ => null,
  };
}

String formatDriverVan(AppLocalizations l10n, DriverVan van) {
  return '${l10n.negotiationVehicle(van.model, van.manufactureYear, van.capacity)} · ${van.plate}';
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

String formatShiftOccupancy(AppLocalizations l10n, ShiftSeats seats) {
  return l10n.driverSeatsOccupancy(
    seats.passengers,
    seats.capacity,
    formatVacancies(l10n, seats),
  );
}

String formatVacancies(AppLocalizations l10n, ShiftSeats seats) {
  return seats.vacancies == 0
      ? l10n.vanCentralShiftFull
      : l10n.vanCentralShiftVacancies(seats.vacancies);
}

String? formatSeatsAfterAccept(AppLocalizations l10n, ShiftSeats seats) {
  final passengers = seats.passengersAfterAccept;
  if (passengers == null) return null;
  return seats.exceedsCapacity
      ? l10n.driverSeatsAfterAcceptOverCapacity(passengers, seats.capacity)
      : l10n.driverSeatsAfterAccept(passengers, seats.capacity);
}

String formatShiftVacancies(AppLocalizations l10n, ShiftSeats seats) {
  return l10n.driverSeatsShiftVacancies(
    operationShiftLabel(l10n, seats.shift),
    formatVacancies(l10n, seats),
  );
}
