import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/share/text_sharer.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_tabs.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_list.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_state.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/formatters/van_student_labels.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_filter_sheet.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_match_sheet.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_students_all_tab.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_students_pending_tab.dart';

class VanStudentsPage extends StatelessWidget {
  const VanStudentsPage({
    required this.vanCaption,
    required this.sharer,
    required this.onAddStudent,
    required this.onOpenStudent,
    this.clock = DateTime.now,
    super.key,
  });

  final String vanCaption;
  final TextSharer sharer;
  final Future<String?> Function() onAddStudent;
  final ValueChanged<DriverStudent> onOpenStudent;
  final DateTime Function() clock;

  String shareTextOf(AppLocalizations l10n, VanStudentsShareRequest request) {
    final studentName = request.studentName;
    return studentName == null
        ? l10n.vanStudentsGroupShareText(request.inviteUrl)
        : l10n.vanStudentsInviteShareText(studentName, request.inviteUrl);
  }

  String noticeTextOf(AppLocalizations l10n, VanStudentsNotice notice) {
    return switch (notice) {
      VanStudentsMergedNotice(:final studentName) => l10n.vanStudentsMerged(
        studentName,
      ),
      VanStudentsDismissedNotice() => l10n.vanStudentsDismissed,
      VanStudentsActionFailedNotice(:final failure) =>
        driverStudentFailureMessage(l10n, failure),
    };
  }

  Future<void> addStudent(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<VanStudentsCubit>();
    final createdName = await onAddStudent();
    if (createdName == null || !context.mounted) return;
    VanepFeedback.showInfo(context, l10n.unlinkedPassengerCreated(createdName));
    await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<VanStudentsCubit>();

    return BlocListener<VanStudentsCubit, VanStudentsState>(
      listenWhen: (previous, current) =>
          current.shareRequest != previous.shareRequest ||
          current.notice != previous.notice,
      listener: (context, state) {
        final shareRequest = state.shareRequest;
        if (shareRequest != null) {
          sharer.shareText(shareTextOf(l10n, shareRequest));
          cubit.clearShareRequest();
        }
        final notice = state.notice;
        if (notice != null) {
          final text = noticeTextOf(l10n, notice);
          if (notice is VanStudentsActionFailedNotice) {
            VanepFeedback.showError(context, text);
          } else {
            VanepFeedback.showInfo(context, text);
          }
          cubit.clearNotice();
        }
      },
      child: BlocBuilder<VanStudentsCubit, VanStudentsState>(
        buildWhen: (previous, current) =>
            current.isSearching != previous.isSearching,
        builder: (context, state) {
          return Scaffold(
            backgroundColor: context.palette.surface,
            appBar: VanepAppBar(
              title: state.isSearching ? null : l10n.vanStudentsTitle,
              titleWidget: state.isSearching
                  ? VanStudentsSearchField(onChanged: cubit.changeQuery)
                  : null,
              caption: vanCaption,
              actions: [
                IconButton(
                  tooltip: state.isSearching
                      ? l10n.vanStudentsSearchClose
                      : l10n.vanStudentsSearchAction,
                  onPressed: state.isSearching
                      ? cubit.closeSearch
                      : cubit.openSearch,
                  icon: Icon(state.isSearching ? Icons.close : Icons.search),
                ),
                if (!state.isSearching)
                  IconButton(
                    tooltip: l10n.vanStudentsAdd,
                    onPressed: () => addStudent(context),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                  ),
              ],
            ),
            body: VanStudentsBody(clock: clock, onOpenStudent: onOpenStudent),
          );
        },
      ),
    );
  }
}

class VanStudentsBody extends StatelessWidget {
  const VanStudentsBody({
    required this.clock,
    required this.onOpenStudent,
    super.key,
  });

  final DateTime Function() clock;
  final ValueChanged<DriverStudent> onOpenStudent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<VanStudentsCubit>();

    return BlocBuilder<VanStudentsCubit, VanStudentsState>(
      builder: (context, state) {
        return switch (state.status) {
          VanStudentsStatus.loading => Center(
            child: CircularProgressIndicator(color: context.palette.action),
          ),
          VanStudentsStatus.loadFailed => VanepErrorView(
            message: l10n.vanStudentsLoadError,
            retryLabel: l10n.driversRetryButton,
            onRetry: cubit.load,
          ),
          VanStudentsStatus.loaded => VanStudentsContent(
            state: state,
            now: clock(),
            onOpenStudent: onOpenStudent,
          ),
        };
      },
    );
  }
}

class VanStudentsContent extends StatelessWidget {
  const VanStudentsContent({
    required this.state,
    required this.now,
    required this.onOpenStudent,
    super.key,
  });

  final VanStudentsState state;
  final DateTime now;
  final ValueChanged<DriverStudent> onOpenStudent;

  Future<void> openFilters(BuildContext context) async {
    final cubit = context.read<VanStudentsCubit>();
    final filter = await showVanStudentFilterSheet(
      context,
      filter: state.filter,
      shifts: shiftsInUse(state.students),
      schools: schoolsInUse(state.students),
    );
    if (filter != null && !cubit.isClosed) cubit.applyFilter(filter);
  }

  Future<void> confirmMatch(BuildContext context, DriverStudent student) async {
    final match = student.familyMatch;
    if (match == null) return;
    final cubit = context.read<VanStudentsCubit>();
    final choice = await showVanStudentMatchSheet(
      context,
      student: student,
      match: match,
    );
    if (cubit.isClosed) return;
    switch (choice) {
      case StudentMatchChoice.same:
        await cubit.mergeFamily(student);
      case StudentMatchChoice.different:
        await cubit.dismissFamilyMatch(student);
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<VanStudentsCubit>();
    final pendingCount = state.pending.length;

    return Column(
      children: [
        VanepTabs<VanStudentsTab>(
          tabs: [
            VanepTab(
              value: VanStudentsTab.all,
              label: l10n.vanStudentsFilterAll,
              count: state.students.length,
            ),
            VanepTab(
              value: VanStudentsTab.pending,
              label: l10n.vanStudentsTabPending,
              count: pendingCount == 0 ? null : pendingCount,
              highlightsCount: true,
            ),
          ],
          selected: state.tab,
          onSelected: cubit.selectTab,
        ),
        Expanded(
          child: RefreshIndicator(
            color: context.palette.action,
            onRefresh: cubit.refresh,
            child: switch (state.tab) {
              VanStudentsTab.all => VanStudentsAllTab(
                state: state,
                now: now,
                onOpenStudent: onOpenStudent,
                onOpenFilters: () => openFilters(context),
                onSeePending: () => cubit.selectTab(VanStudentsTab.pending),
              ),
              VanStudentsTab.pending => VanStudentsPendingTab(
                state: state,
                now: now,
                onOpenStudent: onOpenStudent,
                onConfirm: (student) => confirmMatch(context, student),
                onInvite: cubit.inviteFamily,
                onShareGroupLink: cubit.shareParentsGroupLink,
              ),
            },
          ),
        ),
      ],
    );
  }
}

class VanStudentsSearchField extends StatefulWidget {
  const VanStudentsSearchField({required this.onChanged, super.key});

  final ValueChanged<String> onChanged;

  @override
  State<VanStudentsSearchField> createState() => VanStudentsSearchFieldState();
}

class VanStudentsSearchFieldState extends State<VanStudentsSearchField> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextField(
      controller: controller,
      autofocus: true,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      cursorColor: context.palette.action,
      style: context.typography.fieldValue,
      decoration: vanepInputDecoration(
        context,
        hintText: l10n.vanStudentsSearchHint,
        prefixIcon: Icons.search,
      ),
    );
  }
}
