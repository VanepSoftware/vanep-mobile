import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

const timelineDotSize = 24.0;

const timelineCurrentRingWidth = 7.0;

const timelineLineWidth = 2.0;

enum VanepTimelineState { done, current, upcoming, failed }

class VanepTimelineEntry {
  const VanepTimelineEntry({
    required this.label,
    this.state = VanepTimelineState.upcoming,
    this.detail,
    this.date,
    this.isBusy = false,
  });

  final String label;
  final VanepTimelineState state;
  final String? detail;

  // At the right of the label: when it happened or until when it can.
  final String? date;

  // Spins at the right, for a step the app is waiting for.
  final bool isBusy;
}

class VanepTimeline extends StatelessWidget {
  const VanepTimeline({required this.entries, super.key});

  final List<VanepTimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, entry) in entries.indexed)
          VanepTimelineRow(entry: entry, isLast: index == entries.length - 1),
      ],
    );
  }
}

class VanepTimelineRow extends StatelessWidget {
  const VanepTimelineRow({
    required this.entry,
    required this.isLast,
    super.key,
  });

  final VanepTimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final state = entry.state;
    final support = context.typography.cardSubtitle;
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                VanepTimelineDot(state: state),
                if (!isLast)
                  Expanded(
                    child: Container(
                      key: const ValueKey('vanep-timeline-line'),
                      width: timelineLineWidth,
                      color: palette.divider,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 2, bottom: isLast ? 0 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.label,
                      style: context.typography.sectionTitle.copyWith(
                        height: 1.35,
                        color: state == VanepTimelineState.upcoming
                            ? palette.textSecondary
                            : palette.textPrimary,
                        fontWeight:
                            state == VanepTimelineState.done ||
                                state == VanepTimelineState.upcoming
                            ? FontWeight.w600
                            : FontWeight.w700,
                      ),
                    ),
                    if (entry.detail case final detail?) ...[
                      const SizedBox(height: 1),
                      Text(detail, style: support),
                    ],
                  ],
                ),
              ),
            ),
            if (entry.date case final date?) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  date,
                  style: support.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
            if (entry.isBusy) ...[
              const SizedBox(width: 8),
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: palette.action,
                      backgroundColor: palette.actionHalo,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class VanepTimelineDot extends StatelessWidget {
  const VanepTimelineDot({required this.state, super.key});

  final VanepTimelineState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final (label, color, icon) = switch (state) {
      VanepTimelineState.done => (
        l10n.timelineStepDone,
        palette.success,
        Icons.check,
      ),
      VanepTimelineState.current => (
        l10n.timelineStepCurrent,
        palette.action,
        null,
      ),
      VanepTimelineState.upcoming => (
        l10n.timelineStepUpcoming,
        palette.textMuted,
        null,
      ),
      VanepTimelineState.failed => (
        l10n.timelineStepFailed,
        palette.danger,
        Icons.close,
      ),
    };
    return Semantics(
      label: label,
      child: Container(
        width: timelineDotSize,
        height: timelineDotSize,
        decoration: BoxDecoration(
          color: palette.card,
          shape: BoxShape.circle,
          border: Border.all(
            color: color,
            width: state == VanepTimelineState.current
                ? timelineCurrentRingWidth
                : timelineLineWidth,
          ),
        ),
        child: icon == null ? null : Icon(icon, size: 15, color: color),
      ),
    );
  }
}
