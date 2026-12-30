import 'package:vanep_mobile/core/domain/schedule/legs_summary.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/family_status.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/unlinked_passenger_draft.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_list.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/failures/cep_failure.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/failures/ibge_locations_failure.dart';
import 'package:vanep_mobile/modules/schools/domain/failures/school_failure.dart';

int daysBetween(DateTime from, DateTime to) {
  final fromDay = DateTime(from.year, from.month, from.day);
  final toDay = DateTime(to.year, to.month, to.day);
  final days = toDay.difference(fromDay).inDays;
  return days < 0 ? 0 : days;
}

String invitedAgoLabel(
  AppLocalizations l10n,
  DateTime invitedAt,
  DateTime now,
) {
  final days = daysBetween(invitedAt.toLocal(), now);
  return days == 0
      ? l10n.vanStudentsInvitedToday
      : l10n.vanStudentsInvitedDaysAgo(days);
}

String studentShiftSubtitle(
  AppLocalizations l10n,
  DriverStudent student,
  OperationShift? shift,
) {
  final legs = legsInShift(student, shift);
  return legs == null
      ? student.schoolName
      : '${student.schoolName} · ${shiftLegsLabel(l10n, legs, otherLegShifts(student, shift))}';
}

String shiftLegsLabel(
  AppLocalizations l10n,
  LegsSummary legs,
  Set<OperationShift?> otherLegShifts,
) {
  if (otherLegShifts.length > 1) {
    return legsSummaryLabel(l10n, LegsSummary.mixed);
  }
  final otherLegShift = otherLegShifts.firstOrNull;
  if (otherLegShift == null) return legsSummaryLabel(l10n, legs);
  return switch (legs) {
    LegsSummary.outboundOnly => l10n.vanStudentsReturnInShift(
      otherLegShift.name,
    ),
    LegsSummary.homeboundOnly => l10n.vanStudentsOutboundInShift(
      otherLegShift.name,
    ),
    LegsSummary.roundTrip || LegsSummary.mixed => legsSummaryLabel(l10n, legs),
  };
}

String upcomingStudentSubtitle(
  AppLocalizations l10n,
  DriverStudent student,
  String startDate,
) {
  return '${student.schoolName} · ${l10n.vanStudentsStartsOn(startDate)}';
}

String outsideStudentSubtitle(
  AppLocalizations l10n,
  DriverStudent student,
  DateTime now,
) {
  final invitedAt = student.invitedAt;
  return student.familyStatus == FamilyStatus.invited && invitedAt != null
      ? invitedAgoLabel(l10n, invitedAt, now)
      : student.schoolName;
}

String studentSchoolAndShift(AppLocalizations l10n, DriverStudent student) {
  final shift = student.schoolShift;
  return shift == null
      ? student.schoolName
      : '${student.schoolName} · ${schoolShiftLabel(l10n, shift)}';
}

String matchNameAndAge(AppLocalizations l10n, FamilyMatch match) {
  final age = match.dependentAge;
  return age == null
      ? match.dependentName
      : l10n.vanStudentsMatchNameWithAge(match.dependentName, age);
}

String shiftGroupTitle(AppLocalizations l10n, OperationShift? shift) {
  return shift == null
      ? l10n.vanStudentsNoShift
      : operationShiftLabel(l10n, shift);
}

String driverStudentFailureMessage(
  AppLocalizations l10n,
  DriverStudentFailure failure,
) {
  return switch (failure) {
    DriverStudentRejectedFailure(:final detail) => detail,
    DriverStudentNetworkFailure() => l10n.vanStudentsNetworkError,
    DriverStudentNotFoundFailure() ||
    DriverStudentUnexpectedFailure() => l10n.vanStudentsActionError,
  };
}

String? unlinkedPassengerErrorText(
  AppLocalizations l10n,
  Set<UnlinkedPassengerDraftError> errors,
  List<UnlinkedPassengerDraftError> candidates,
) {
  for (final error in candidates) {
    if (errors.contains(error)) return unlinkedPassengerErrorLabel(l10n, error);
  }
  return null;
}

String unlinkedPassengerErrorLabel(
  AppLocalizations l10n,
  UnlinkedPassengerDraftError error,
) {
  return switch (error) {
    UnlinkedPassengerDraftError.nameRequired =>
      l10n.unlinkedPassengerErrorNameRequired,
    UnlinkedPassengerDraftError.nameTooLong =>
      l10n.unlinkedPassengerErrorNameTooLong,
    UnlinkedPassengerDraftError.schoolRequired =>
      l10n.unlinkedPassengerErrorSchoolRequired,
    UnlinkedPassengerDraftError.schoolShiftRequired =>
      l10n.unlinkedPassengerErrorSchoolShiftRequired,
    UnlinkedPassengerDraftError.cityRequired ||
    UnlinkedPassengerDraftError.streetRequired ||
    UnlinkedPassengerDraftError.zipCodeInvalid =>
      l10n.postalAddressFieldRequiredError,
    UnlinkedPassengerDraftError.legRequired =>
      l10n.unlinkedPassengerErrorLegRequired,
    UnlinkedPassengerDraftError.notesTooLong =>
      l10n.unlinkedPassengerErrorNotesTooLong,
  };
}

String cepFailureLabel(AppLocalizations l10n, CepFailure failure) {
  return switch (failure) {
    CepFailure.invalidFormat => l10n.cepFailureInvalidFormat,
    CepFailure.notFound => l10n.cepFailureNotFound,
    CepFailure.cityNotInCatalog => l10n.cepFailureCityNotInCatalog,
    CepFailure.rateLimited => l10n.cepFailureRateLimited,
    CepFailure.unavailable => l10n.cepFailureUnavailable,
    CepFailure.network => l10n.cepFailureNetwork,
    CepFailure.unexpected => l10n.cepFailureUnexpected,
  };
}

String catalogFailureLabel(
  AppLocalizations l10n,
  IbgeLocationsFailure failure,
) {
  return switch (failure) {
    IbgeLocationsFailure.ufMissing => l10n.ibgeLocationsFailureUfMissing,
    IbgeLocationsFailure.ufNotFound => l10n.ibgeLocationsFailureUfNotFound,
    IbgeLocationsFailure.network => l10n.ibgeLocationsFailureNetwork,
    IbgeLocationsFailure.unexpected => l10n.ibgeLocationsFailureUnexpected,
  };
}

String schoolFailureLabel(AppLocalizations l10n, SchoolFailure failure) {
  return switch (failure) {
    SchoolRejectedFailure(:final detail) =>
      detail.trim().isEmpty ? l10n.vanStudentsActionError : detail,
    SchoolNetworkFailure() => l10n.vanStudentsNetworkError,
    SchoolUnexpectedFailure() => l10n.vanStudentsActionError,
  };
}
