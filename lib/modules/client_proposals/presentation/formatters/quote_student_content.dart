import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/quote_request_setup.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';

// The school days come from the dependent; the legs, from the draft.
List<VanepStudentDay> quoteStudentDays(
  AppLocalizations l10n,
  QuoteStudent student,
  RequestDraftItem? item,
) {
  return [
    for (final weekday in Weekday.values)
      if (student.week.shiftsByDay[weekday] case final shift?)
        VanepStudentDay(
          weekday: weekday,
          shiftLabel: schoolShiftLabel(l10n, shift),
          hasOutbound: item?.hasLeg(weekday, RouteLeg.outbound) ?? false,
          hasHomebound: item?.hasLeg(weekday, RouteLeg.homebound) ?? false,
        ),
  ];
}

VanepStudentDetailContent quoteStudentContent(
  AppLocalizations l10n,
  QuoteStudent student,
  RequestDraftItem? item,
) {
  final dependent = student.dependent;
  final school = dependent.school;
  final address = dependent.address;
  return VanepStudentDetailContent(
    name: dependent.name,
    seed: dependent.token,
    school: school == null ? null : schoolPlaceOf(school.name, school.address),
    pickup: address == null ? null : fullPickupPlaceOf(address),
    pickupNote: l10n.proposalDetailPrivacyNotice,
    days: quoteStudentDays(l10n, student, item),
    daysNote: l10n.studentDetailRegisteredShifts,
  );
}
