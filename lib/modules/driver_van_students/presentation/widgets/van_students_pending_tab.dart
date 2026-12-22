import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_message.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/family_status.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_list.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_state.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/formatters/van_student_labels.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_row.dart';

class VanStudentsPendingTab extends StatelessWidget {
  const VanStudentsPendingTab({
    required this.state,
    required this.now,
    required this.onOpenStudent,
    required this.onConfirm,
    required this.onInvite,
    required this.onShareGroupLink,
    super.key,
  });

  final VanStudentsState state;
  final DateTime now;
  final ValueChanged<DriverStudent> onOpenStudent;
  final ValueChanged<DriverStudent> onConfirm;
  final ValueChanged<DriverStudent> onInvite;
  final VoidCallback onShareGroupLink;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (toConfirm, outside) = splitByMatch(state.visiblePending);
    final groupLinkButton = VanepSecondaryButton(
      compact: true,
      label: l10n.vanStudentsShareGroupLink,
      icon: Icons.share_outlined,
      isLoading: state.isSharingGroupLink,
      onPressed: onShareGroupLink,
    );

    return ListView(
      key: const PageStorageKey(VanStudentsTab.pending),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        if (toConfirm.isEmpty && outside.isEmpty)
          VanepEmptyMessage(
            text: state.pending.isEmpty
                ? l10n.vanStudentsNoPending
                : l10n.vanStudentsEmptyFiltered,
          ),
        if (toConfirm.isNotEmpty)
          VanepSection(
            muted: true,
            title: toConfirm.length == 1
                ? l10n.vanStudentsConfirmTitle
                : l10n.vanStudentsSectionCount(
                    l10n.vanStudentsConfirmTitle,
                    toConfirm.length,
                  ),
            child: VanStudentsCard(
              highlighted: true,
              rows: [
                for (final student in toConfirm)
                  VanStudentMatchRow(
                    student: student,
                    isBusy: state.isBusy(student.token),
                    onSee: () => onConfirm(student),
                  ),
              ],
            ),
          ),
        if (toConfirm.isNotEmpty && outside.isNotEmpty)
          const SizedBox(height: 24),
        if (outside.isNotEmpty)
          VanepSection(
            muted: true,
            title: l10n.vanStudentsSectionCount(
              l10n.vanStudentsOutsideTitle,
              outside.length,
            ),
            trailing: groupLinkButton,
            child: VanStudentsCard(
              rows: [
                for (final student in outside)
                  VanStudentRow(
                    name: student.name,
                    subtitle: outsideStudentSubtitle(l10n, student, now),
                    onTap: () => onOpenStudent(student),
                    trailing: VanStudentInviteAction(
                      status: student.familyStatus,
                      isBusy: state.isBusy(student.token),
                      onInvite: () => onInvite(student),
                    ),
                  ),
              ],
            ),
          ),
        if (outside.isEmpty && !state.isSearching) ...[
          if (toConfirm.isNotEmpty) const SizedBox(height: 24),
          Center(child: groupLinkButton),
        ],
      ],
    );
  }
}

class VanStudentMatchRow extends StatelessWidget {
  const VanStudentMatchRow({
    required this.student,
    required this.isBusy,
    required this.onSee,
    super.key,
  });

  final DriverStudent student;
  final bool isBusy;
  final VoidCallback onSee;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return InkWell(
      onTap: isBusy ? null : onSee,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const VanepIconBadge(
              icon: Icons.family_restroom,
              size: 44,
              tone: VanepIconBadgeTone.solid,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.name, style: context.typography.cardTitle),
                  const SizedBox(height: 2),
                  Text(
                    l10n.vanStudentsSameStudent,
                    style: context.typography.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            VanepPrimaryButton(
              compact: true,
              label: l10n.vanStudentsSee,
              trailingIcon: Icons.arrow_forward_rounded,
              isLoading: isBusy,
              onPressed: onSee,
            ),
          ],
        ),
      ),
    );
  }
}

class VanStudentInviteAction extends StatelessWidget {
  const VanStudentInviteAction({
    required this.status,
    required this.isBusy,
    required this.onInvite,
    super.key,
  });

  final FamilyStatus status;
  final bool isBusy;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (isBusy) {
      return SizedBox.square(
        dimension: 44,
        child: Center(
          child: SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.palette.action,
            ),
          ),
        ),
      );
    }
    return VanepLinkButton(
      label: status == FamilyStatus.invited
          ? l10n.vanStudentsResend
          : l10n.vanStudentsInvite,
      onPressed: onInvite,
    );
  }
}
