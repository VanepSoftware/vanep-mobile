import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_message.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_toolbar_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_list.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_state.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/formatters/van_student_labels.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_row.dart';

class VanStudentsAllTab extends StatelessWidget {
  const VanStudentsAllTab({
    required this.state,
    required this.now,
    required this.onOpenStudent,
    required this.onOpenFilters,
    required this.onSeePending,
    super.key,
  });

  final VanStudentsState state;
  final DateTime now;
  final ValueChanged<DriverStudent> onOpenStudent;
  final VoidCallback onOpenFilters;
  final VoidCallback onSeePending;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pendingCount = state.pending.length;
    final showsPendingCard = pendingCount > 0 && !state.isSearching;
    final bottomInset = max(24.0, MediaQuery.paddingOf(context).bottom + 8);
    final (upcoming, onRoute) = splitByStart(state.visibleStudents, now);
    final groups = groupByShift(onRoute, state.filter);

    VanStudentRow row(DriverStudent student, String subtitle) => VanStudentRow(
      name: student.name,
      subtitle: subtitle,
      isPending: !student.familyStatus.hasFamily,
      onTap: () => onOpenStudent(student),
    );

    if (state.students.isEmpty) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [VanepEmptyMessage(text: l10n.vanStudentsEmpty)],
      );
    }
    return Stack(
      children: [
        CustomScrollView(
          key: const PageStorageKey(VanStudentsTab.all),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (upcoming.isNotEmpty)
              VanStudentsStickyGroup(
                title: l10n.vanStudentsUpcomingTitle,
                rows: [
                  for (final student in upcoming)
                    row(
                      student,
                      upcomingStudentSubtitle(
                        l10n,
                        student,
                        formatDayAndMonth(l10n, student.startsOn!),
                      ),
                    ),
                ],
              ),
            for (final group in groups)
              VanStudentsStickyGroup(
                title: shiftGroupTitle(l10n, group.shift),
                rows: [
                  for (final student in group.students)
                    row(
                      student,
                      studentShiftSubtitle(l10n, student, group.shift),
                    ),
                ],
              ),
            if (upcoming.isEmpty && groups.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: VanepEmptyMessage(text: l10n.vanStudentsEmptyFiltered),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: bottomInset + (showsPendingCard ? 96 : 0),
              ),
            ),
          ],
        ),
        Positioned(
          top: 8,
          right: 20,
          child: VanepToolbarButton(
            icon: Icons.tune_rounded,
            label: l10n.findVanFiltersButton,
            highlighted: state.filter.count > 0,
            badgeCount: state.filter.count,
            badgeLabel: l10n.findVanFiltersAppliedCount(state.filter.count),
            onTap: onOpenFilters,
          ),
        ),
        if (showsPendingCard)
          Positioned(
            left: 12,
            right: 12,
            bottom: bottomInset,
            child: VanStudentsPendingCard(
              count: pendingCount,
              onSee: onSeePending,
            ),
          ),
      ],
    );
  }
}

class VanStudentsStickyGroup extends StatelessWidget {
  const VanStudentsStickyGroup({
    required this.title,
    required this.rows,
    super.key,
  });

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SliverMainAxisGroup(
      slivers: [
        PinnedHeaderSliver(
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            color: context.palette.surface,
            alignment: Alignment.centerLeft,
            // Leaves room for the filter button, fixed over the list.
            padding: EdgeInsets.fromLTRB(
              24,
              8,
              56 + MediaQuery.textScalerOf(context).scale(94),
              8,
            ),
            child: Semantics(
              header: true,
              child: Text(
                l10n.vanStudentsSectionCount(title, rows.length),
                style: context.typography.ratingLabel.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(child: VanStudentsCard(rows: rows)),
        ),
      ],
    );
  }
}

class VanStudentsPendingCard extends StatelessWidget {
  const VanStudentsPendingCard({
    required this.count,
    required this.onSee,
    super.key,
  });

  final int count;
  final VoidCallback onSee;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        boxShadow: [
          BoxShadow(
            color: VanepColors.brandNavyDeep.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: VanepCard(
        color: context.palette.infoSurface,
        borderColor: context.palette.infoBorder,
        padding: const EdgeInsets.all(14),
        onTap: onSee,
        child: Row(
          children: [
            const VanepIconBadge(
              icon: Icons.assignment_late,
              size: 44,
              tone: VanepIconBadgeTone.solid,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.vanStudentsPendingCount(count),
                style: context.typography.cardTitle,
              ),
            ),
            const SizedBox(width: 12),
            VanepPrimaryButton(
              compact: true,
              label: l10n.vanStudentsSee,
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: onSee,
            ),
          ],
        ),
      ),
    );
  }
}
