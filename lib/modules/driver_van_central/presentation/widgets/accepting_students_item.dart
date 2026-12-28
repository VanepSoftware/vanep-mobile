import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';

// Null until the driver is approved: only then can new students be accepted.
VanepMenuItem? acceptingStudentsItem(
  BuildContext context, {
  required DriverAttendance? attendance,
  required bool isChanging,
  required ValueChanged<bool> onChanged,
  Widget? leading,
  String? acceptingHint,
}) {
  if (attendance == null || !attendance.approved) return null;
  final accepting = attendance.acceptingStudents;
  return VanepMenuItem(
    label: AppLocalizations.of(context)!.vanCentralAccepting,
    icon: Icons.how_to_reg_outlined,
    leading: leading,
    subtitle: accepting ? acceptingHint : null,
    onTap: isChanging ? null : () => onChanged(!accepting),
    trailing: Switch(
      value: accepting,
      activeTrackColor: context.palette.action,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      onChanged: isChanging ? null : onChanged,
    ),
  );
}
