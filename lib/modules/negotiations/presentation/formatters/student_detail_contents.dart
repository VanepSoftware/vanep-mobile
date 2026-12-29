import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

List<VanepStudentDay> studentDaysOfRequest(
  AppLocalizations l10n,
  List<RequestedDay> days,
) {
  return [
    for (final weekday in Weekday.values)
      if (days.where((day) => day.weekday == weekday).toList()
          case final sameDay when sameDay.isNotEmpty)
        VanepStudentDay(
          weekday: weekday,
          shiftLabel: switch ({
            for (final day in sameDay)
              if (day.schoolShift case final shift?)
                schoolShiftLabel(l10n, shift),
          }) {
            final labels when labels.isEmpty => null,
            final labels => labels.join(' · '),
          },
          hasOutbound: sameDay.any((day) => day.needsOutbound),
          hasHomebound: sameDay.any((day) => day.needsReturn),
        ),
  ];
}

VanepStudentDetailContent driverRequestStudentContent(
  AppLocalizations l10n,
  DriverRequestItem item, {
  // The week of a proposal still being written, in the place of the requested
  // one.
  List<ScheduleSlot>? slots,
}) {
  final schoolName = item.schoolName;
  return VanepStudentDetailContent(
    name: item.dependentFirstName,
    seed: item.dependentToken,
    ageLabel: studentAgeLabel(l10n, item.dependentAge),
    school: schoolName == null
        ? null
        : schoolPlaceOf(schoolName, item.schoolAddress),
    pickup: areaPickupPlaceOf(
      neighborhood: item.pickupNeighborhood,
      cityName: item.pickupCityName,
      stateUf: item.pickupStateUf,
    ),
    pickupNote: l10n.studentDetailDriverPickupNote,
    days: slots == null
        ? studentDaysOfRequest(l10n, item.days)
        : studentDaysOfSlots(l10n, slots),
  );
}

VanepStudentDetailContent clientRequestStudentContent(
  AppLocalizations l10n,
  ClientRequestItem item,
) {
  final schoolName = item.schoolName;
  return VanepStudentDetailContent(
    name: item.dependentName,
    seed: item.dependentToken,
    school: schoolName == null ? null : schoolPlaceOf(schoolName, null),
    pickup: areaPickupPlaceOf(
      neighborhood: item.pickupNeighborhood,
      cityName: item.pickupCityName,
      stateUf: item.pickupStateUf,
    ),
    pickupNote: l10n.proposalDetailPrivacyNotice,
    days: studentDaysOfRequest(l10n, item.days),
  );
}

String proposalStudentName(ProposalItem item) {
  final fullName = item.dependentName?.trim();
  return fullName == null || fullName.isEmpty
      ? item.dependentFirstName
      : fullName;
}

VanepStudentPlace? proposalSchoolPlace(ProposalItem item) {
  final schoolName = item.schoolName;
  return schoolName == null
      ? null
      : schoolPlaceOf(schoolName, item.schoolAddress);
}

VanepStudentDetailContent clientProposalStudentContent(
  AppLocalizations l10n,
  Proposal proposal,
  ProposalItem item,
) {
  final pickupAddress = item.pickupAddress;
  return VanepStudentDetailContent(
    name: proposalStudentName(item),
    seed: item.dependentToken,
    school: proposalSchoolPlace(item),
    pickup: pickupAddress == null
        ? areaPickupPlaceOf(
            neighborhood: item.pickupNeighborhood,
            cityName: item.pickupCityName,
            stateUf: item.pickupStateUf,
          )
        : fullPickupPlaceOf(pickupAddress),
    pickupRows: waitAtStopRows(l10n, proposal.driverWaitToleranceMinutes),
    pickupNote: l10n.proposalDetailPrivacyNotice,
    days: studentDaysOfSlots(l10n, item.slots),
  );
}

VanepStudentDetailContent driverProposalStudentContent(
  AppLocalizations l10n,
  Proposal proposal,
  ProposalItem item,
) {
  return VanepStudentDetailContent(
    name: item.dependentFirstName,
    seed: item.dependentToken,
    ageLabel: studentAgeLabel(l10n, item.dependentAge),
    school: proposalSchoolPlace(item),
    pickup: areaPickupPlaceOf(
      neighborhood: item.pickupNeighborhood,
      cityName: item.pickupCityName,
      stateUf: item.pickupStateUf,
    ),
    pickupRows: waitAtStopRows(l10n, proposal.driverWaitToleranceMinutes),
    pickupNote: l10n.studentDetailDriverPickupNote,
    days: studentDaysOfSlots(l10n, item.slots),
  );
}
