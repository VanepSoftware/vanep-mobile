import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/postal_address_display.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

String? studentAgeLabel(AppLocalizations l10n, int? age) {
  return age == null ? null : l10n.dependentsAgeYears(age);
}

String cityAndUf(String? cityName, String? stateUf) {
  return [
    ?cityName,
    ?stateUf,
  ].where((part) => part.trim().isNotEmpty).join('/');
}

VanepStudentPlace schoolPlaceOf(String name, PostalAddress? address) {
  if (address == null) return VanepStudentPlace(title: name);
  final fields = postalAddressFieldsOf(address);
  return VanepStudentPlace(
    title: name,
    details: [
      fields.street,
      fields.cityState,
    ].where((part) => part.trim().isNotEmpty).join(', '),
  );
}

VanepStudentPlace fullPickupPlaceOf(PostalAddress address) {
  final fields = postalAddressFieldsOf(address);
  return VanepStudentPlace(title: fields.street, details: fields.details);
}

// Before acceptance the driver knows only the neighborhood and the city.
VanepStudentPlace? areaPickupPlaceOf({
  String? neighborhood,
  String? cityName,
  String? stateUf,
}) {
  final city = cityAndUf(cityName, stateUf);
  final area = neighborhood?.trim();
  if (area != null && area.isNotEmpty) {
    return VanepStudentPlace(title: area, details: city.isEmpty ? null : city);
  }
  return city.isEmpty ? null : VanepStudentPlace(title: city);
}

List<VanepStudentDay> studentDaysOfSlots(
  AppLocalizations l10n,
  List<ScheduleSlot> slots,
) {
  return [
    for (final weekday in Weekday.values)
      if (slots.where((slot) => slot.weekday == weekday).toList()
          case final daySlots when daySlots.isNotEmpty)
        VanepStudentDay(
          weekday: weekday,
          shiftLabel: [
            for (final shift in OperationShift.values)
              if (daySlots.any((slot) => slot.shift == shift))
                operationShiftLabel(l10n, shift),
          ].join(' · '),
          hasOutbound: daySlots.any((slot) => slot.leg == RouteLeg.outbound),
          hasHomebound: daySlots.any((slot) => slot.leg == RouteLeg.homebound),
          outboundTime: earliestPickupOf(daySlots, RouteLeg.outbound),
          homeboundTime: earliestPickupOf(daySlots, RouteLeg.homebound),
        ),
  ];
}

ClockTime? earliestPickupOf(Iterable<ScheduleSlot> slots, RouteLeg leg) {
  final times = [
    for (final slot in slots)
      if (slot.leg == leg) slot.pickupTime,
  ]..sort();
  return times.firstOrNull;
}

// The driver's wait at the stop is the same every day, so it is shown once.
List<VanepStudentInfo> waitAtStopRows(
  AppLocalizations l10n,
  int? toleranceMinutes,
) {
  if (toleranceMinutes == null) return const [];
  return [
    VanepStudentInfo(
      label: l10n.studentDetailWaitAtStop,
      values: [l10n.studentDetailWaitValue(toleranceMinutes)],
    ),
  ];
}
