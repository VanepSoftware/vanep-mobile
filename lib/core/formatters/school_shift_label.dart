import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

String formatShift(AppLocalizations l10n, SchoolShift shift) {
  return switch (shift) {
    SchoolShift.morning => l10n.clientHomeShiftMorning,
    SchoolShift.afternoon => l10n.clientHomeShiftAfternoon,
    SchoolShift.night => l10n.clientHomeShiftNight,
    SchoolShift.fullTime => l10n.clientHomeShiftFullTime,
  };
}

String schoolShiftLabel(AppLocalizations l10n, SchoolShift shift) {
  return switch (shift) {
    SchoolShift.morning => l10n.schoolShiftMorning,
    SchoolShift.afternoon => l10n.schoolShiftAfternoon,
    SchoolShift.night => l10n.schoolShiftNight,
    SchoolShift.fullTime => l10n.schoolShiftFullTime,
  };
}

String formatApiSchoolShift(AppLocalizations l10n, String? raw) {
  final shift = SchoolShift.fromApi(raw);
  return shift == null ? raw ?? '' : formatShift(l10n, shift);
}
