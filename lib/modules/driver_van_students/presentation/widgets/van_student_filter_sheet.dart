import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_filter_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_filter.dart';

Future<VanStudentFilter?> showVanStudentFilterSheet(
  BuildContext context, {
  required VanStudentFilter filter,
  required List<OperationShift> shifts,
  required List<String> schools,
}) {
  return showVanepSheet<VanStudentFilter>(
    context: context,
    builder: (_) => VanStudentFilterSheet(
      initialFilter: filter,
      shifts: shifts,
      schools: schools,
    ),
  );
}

class VanStudentFilterSheet extends StatefulWidget {
  const VanStudentFilterSheet({
    required this.initialFilter,
    required this.shifts,
    required this.schools,
    super.key,
  });

  final VanStudentFilter initialFilter;
  final List<OperationShift> shifts;
  final List<String> schools;

  @override
  State<VanStudentFilterSheet> createState() => VanStudentFilterSheetState();
}

class VanStudentFilterSheetState extends State<VanStudentFilterSheet> {
  late VanStudentFilter filter = widget.initialFilter;

  void change(VanStudentFilter changed) => setState(() => filter = changed);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 8),
            VanepSheetHeader(
              title: l10n.findVanFiltersSheetTitle,
              action: filter.count == 0
                  ? null
                  : VanepLinkButton(
                      label: l10n.findVanFiltersClear,
                      onPressed: () => change(const VanStudentFilter()),
                    ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.shifts.isNotEmpty) ...[
                      StudentFilterGroup(
                        title: l10n.vanStudentsShiftFilterLabel,
                        chips: [
                          for (final shift in widget.shifts)
                            VanepFilterChip(
                              label: operationShiftLabel(l10n, shift),
                              isSelected: filter.shifts.contains(shift),
                              onTap: () => change(filter.toggleShift(shift)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    StudentFilterGroup(
                      title: l10n.vanStudentsFilterSchool,
                      chips: [
                        for (final school in widget.schools)
                          VanepFilterChip(
                            label: school,
                            isSelected: filter.schools.contains(school),
                            onTap: () => change(filter.toggleSchool(school)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            VanepPrimaryButton(
              label: l10n.findVanFiltersApply,
              onPressed: () => Navigator.of(context).pop(filter),
            ),
          ],
        ),
      ),
    );
  }
}

class StudentFilterGroup extends StatelessWidget {
  const StudentFilterGroup({
    required this.title,
    required this.chips,
    super.key,
  });

  final String title;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.typography.fieldLabel),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: chips),
      ],
    );
  }
}
