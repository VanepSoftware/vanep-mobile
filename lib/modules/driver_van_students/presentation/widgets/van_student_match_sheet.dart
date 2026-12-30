import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/formatters/van_student_labels.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_row.dart';

enum StudentMatchChoice { same, different }

Future<StudentMatchChoice?> showVanStudentMatchSheet(
  BuildContext context, {
  required DriverStudent student,
  required FamilyMatch match,
}) {
  return showVanepSheet<StudentMatchChoice>(
    context: context,
    builder: (_) => VanStudentMatchSheet(student: student, match: match),
  );
}

class VanStudentMatchSheet extends StatelessWidget {
  const VanStudentMatchSheet({
    required this.student,
    required this.match,
    super.key,
  });

  final DriverStudent student;
  final FamilyMatch match;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    void choose(StudentMatchChoice choice) => Navigator.of(context).pop(choice);

    return VanepSheetLayout(
      title: l10n.vanStudentsSameStudent,
      showsClose: true,
      secondaryLabel: l10n.vanStudentsMatchDismiss,
      onSecondary: () => choose(StudentMatchChoice.different),
      primaryLabel: l10n.vanStudentsMatchSame,
      onPrimary: () => choose(StudentMatchChoice.same),
      children: [
        Text(
          l10n.vanStudentsMatchMessage,
          style: context.typography.cardSubtitle,
        ),
        const SizedBox(height: 16),
        VanStudentsCard(
          rows: [
            StudentRecordRow(
              icon: Icons.airport_shuttle,
              tone: VanepIconBadgeTone.neutral,
              source: l10n.vanStudentsMatchFromDriver,
              name: student.name,
              detail: studentSchoolAndShift(l10n, student),
            ),
            StudentRecordRow(
              icon: Icons.family_restroom,
              tone: VanepIconBadgeTone.tinted,
              source: l10n.vanStudentsMatchFromFamily,
              name: matchNameAndAge(l10n, match),
              detail: l10n.vanStudentsMatchGuardian(match.clientName),
            ),
          ],
        ),
      ],
    );
  }
}

class StudentRecordRow extends StatelessWidget {
  const StudentRecordRow({
    required this.icon,
    required this.tone,
    required this.source,
    required this.name,
    required this.detail,
    super.key,
  });

  final IconData icon;
  final VanepIconBadgeTone tone;
  final String source;
  final String name;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          VanepIconBadge(icon: icon, size: 44, tone: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source,
                  style: context.typography.ratingLabel.copyWith(
                    fontSize: 12,
                    color: context.palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(name, style: context.typography.cardTitle),
                const SizedBox(height: 2),
                Text(detail, style: context.typography.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
