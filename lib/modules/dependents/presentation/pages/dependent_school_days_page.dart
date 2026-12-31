import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_school_days_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_school_days_state.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_contract_lock.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_editor_frame.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependents_list_card.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

Future<SchoolWeek?> openDependentSchoolDays(
  BuildContext context, {
  required Dependent dependent,
}) {
  final isLocked = findContractInProgress(context, dependent) != null;
  return Navigator.of(context).push<SchoolWeek>(
    MaterialPageRoute<SchoolWeek>(
      builder: (_) =>
          DependentSchoolDaysPage(dependent: dependent, isLocked: isLocked),
    ),
  );
}

class DependentSchoolDaysPage extends StatelessWidget {
  const DependentSchoolDaysPage({
    required this.dependent,
    required this.isLocked,
    super.key,
  });

  final Dependent dependent;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onLockedTap = isLocked
        ? () => showContractChangeNotice(
            context,
            text: l10n.dependentContractLocksSchoolDays,
          )
        : null;

    return BlocProvider(
      create: (_) =>
          getIt<DependentSchoolDaysCubit>(param1: dependent.token)..load(),
      child: DependentEditorFrame(
        title: l10n.dependentRowSchoolDays,
        caption: dependentFirstName(dependent.name),
        body: DependentSchoolDaysBody(onLockedTap: onLockedTap),
        bottomBar:
            DependentEditorSaveBar<
              DependentSchoolDaysCubit,
              DependentSchoolDaysState
            >(
              label: l10n.dependentEditorSave,
              onLockedTap: onLockedTap,
              onSaved: (state) => Navigator.of(context).pop(state.week),
            ),
      ),
    );
  }
}

class DependentSchoolDaysBody extends StatelessWidget {
  const DependentSchoolDaysBody({this.onLockedTap, super.key});

  final VoidCallback? onLockedTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DependentSchoolDaysCubit>();

    return BlocConsumer<DependentSchoolDaysCubit, DependentSchoolDaysState>(
      listenWhen: (previous, current) =>
          current.failure != previous.failure &&
          current.failure != null &&
          !current.hasLoadFailed,
      listener: (context, state) => VanepFeedback.showError(
        context,
        dependentFailureLabel(l10n, state.failure!),
      ),
      builder: (context, state) {
        if (state.isLoading) return const DependentSchoolDaysSkeleton();
        if (state.hasLoadFailed) {
          return VanepLoadFailedView(onRetry: cubit.load);
        }
        return VanepSection(
          title: l10n.dependentSchoolDaysWeek,
          note: l10n.dependentSchoolDayCount(state.week.dayCount),
          child: DependentLockedArea(
            onLockedTap: onLockedTap,
            child: DependentsListCard(
              rows: [
                for (final day in Weekday.values)
                  DependentSchoolDayRow(
                    day: day,
                    shift: state.week.shiftOf(day),
                    enabled: !state.isSaving,
                    onToggle: (isOn) =>
                        isOn ? cubit.turnOn(day) : cubit.turnOff(day),
                    onShiftChanged: (shift) => cubit.changeShift(day, shift),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class DependentSchoolDayRow extends StatelessWidget {
  const DependentSchoolDayRow({
    required this.day,
    required this.shift,
    required this.enabled,
    required this.onToggle,
    required this.onShiftChanged,
    super.key,
  });

  final Weekday day;
  final SchoolShift? shift;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final ValueChanged<SchoolShift> onShiftChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shift = this.shift;
    final dayName = weekdayLabel(l10n, day);
    final isOn = shift != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Semantics(
            label: l10n.dependentSchoolDayHasClass(dayName),
            child: Switch(
              value: isOn,
              activeTrackColor: context.palette.action,
              onChanged: enabled ? onToggle : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              dayName,
              style: context.typography.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: isOn ? FontWeight.w700 : FontWeight.w600,
                color: isOn
                    ? context.palette.textPrimary
                    : context.palette.textSecondary,
              ),
            ),
          ),
          if (shift == null)
            Text(
              l10n.dependentSchoolDayOff,
              style: context.typography.cardSubtitle.copyWith(
                fontWeight: FontWeight.w600,
              ),
            )
          else
            DependentSchoolShiftPicker(
              dayName: dayName,
              shift: shift,
              enabled: enabled,
              onChanged: onShiftChanged,
            ),
        ],
      ),
    );
  }
}

class DependentSchoolShiftPicker extends StatelessWidget {
  const DependentSchoolShiftPicker({
    required this.dayName,
    required this.shift,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final String dayName;
  final SchoolShift shift;
  final bool enabled;
  final ValueChanged<SchoolShift> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shiftName = schoolShiftLabel(l10n, shift);

    return PopupMenuButton<SchoolShift>(
      tooltip: l10n.dependentSchoolDayShift(dayName, shiftName),
      enabled: enabled,
      initialValue: shift,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final option in SchoolShift.values)
          PopupMenuItem(
            value: option,
            child: Text(schoolShiftLabel(l10n, option)),
          ),
      ],
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 14, right: 10),
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: context.palette.inputBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              shiftName,
              style: context.typography.ratingLabel.copyWith(fontSize: 14),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more,
              size: 20,
              color: context.palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class DependentSchoolDaysSkeleton extends StatelessWidget {
  const DependentSchoolDaysSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSection(
      title: AppLocalizations.of(context)!.dependentSchoolDaysWeek,
      child: VanepSkeleton(
        child: DependentsListCard(
          rows: [
            for (final _ in Weekday.values)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Bone(
                      width: 52,
                      height: 32,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    const SizedBox(width: 12),
                    Bone(
                      width: 72,
                      height: 14,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
