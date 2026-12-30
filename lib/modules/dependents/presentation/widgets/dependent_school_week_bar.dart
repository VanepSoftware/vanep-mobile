import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/school_week_bar.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

Color schoolWeekSegmentColor(VanepPalette palette, SchoolWeekSegment segment) {
  return switch (segment) {
    SchoolWeekSegment.none => palette.scheduleEmpty,
    SchoolWeekSegment.partTime => palette.schedulePartTime,
    SchoolWeekSegment.fullTime => palette.scheduleFullTime,
  };
}

class DependentSchoolWeekBar extends StatelessWidget {
  const DependentSchoolWeekBar({required this.week, super.key});

  final SchoolWeek week;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final segments = describeSchoolWeekBar(week);

    return ExcludeSemantics(
      child: Row(
        children: [
          for (final day in Weekday.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: schoolWeekSegmentColor(
                          context.palette,
                          segments[day.index],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      weekdayInitial(l10n, day),
                      style: context.typography.cardSubtitle.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DependentSchoolWeekBarSkeleton extends StatelessWidget {
  const DependentSchoolWeekBarSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const VanepSkeleton(child: Bone(height: 22, width: double.infinity));
  }
}
