import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

String clientVanShiftLabel(AppLocalizations l10n, SchoolShift? shift) {
  if (shift == null) return '';
  final formatted = formatShift(l10n, shift).trim();
  if (formatted.isEmpty) return '';
  return formatted[0].toUpperCase() + formatted.substring(1);
}
